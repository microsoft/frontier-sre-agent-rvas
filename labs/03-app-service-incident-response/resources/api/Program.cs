using System.Net;
using Azure.Identity;
using Azure.Monitor.OpenTelemetry.AspNetCore;
using Microsoft.Azure.Cosmos;

var builder = WebApplication.CreateBuilder(args);

if (!string.IsNullOrEmpty(builder.Configuration["APPLICATIONINSIGHTS_CONNECTION_STRING"]))
{
    builder.Services.AddOpenTelemetry().UseAzureMonitor();
}

builder.Services.AddSingleton<FaultState>(sp =>
{
    var config = sp.GetRequiredService<IConfiguration>();
    var state = new FaultState(sp.GetRequiredService<ILogger<FaultState>>());
    state.SetLatency(config.GetValue<int>("Fault:LatencyMs"));
    if (config.GetValue<bool>("Fault:CpuBurn"))
    {
        state.StartCpuBurn();
    }
    return state;
});

builder.Services.AddSingleton<CosmosClient>(sp =>
{
    var config = sp.GetRequiredService<IConfiguration>();
    var endpoint = config["Cosmos:Endpoint"]
        ?? throw new InvalidOperationException("Cosmos:Endpoint is not configured.");
    return new CosmosClient(endpoint, new DefaultAzureCredential(), new CosmosClientOptions
    {
        ApplicationName = "incident-api",
        ConnectionMode = ConnectionMode.Gateway,
        RequestTimeout = TimeSpan.FromSeconds(10),
        UseSystemTextJsonSerializerWithOptions = new System.Text.Json.JsonSerializerOptions
        {
            PropertyNamingPolicy = System.Text.Json.JsonNamingPolicy.CamelCase
        }
    });
});

builder.Services.AddSingleton<Container>(sp =>
{
    var config = sp.GetRequiredService<IConfiguration>();
    return sp.GetRequiredService<CosmosClient>().GetContainer(
        config["Cosmos:Database"] ?? "incidentdb",
        config["Cosmos:Container"] ?? "items");
});

var app = builder.Build();
var adminKey = app.Configuration["Admin:Key"];

// Injected latency applies to the data path only, so /healthz stays an independent signal.
app.Use(async (context, next) =>
{
    var faults = context.RequestServices.GetRequiredService<FaultState>();
    if (faults.LatencyMs > 0 && context.Request.Path.StartsWithSegments("/items"))
    {
        await Task.Delay(faults.LatencyMs, context.RequestAborted);
    }
    await next();
});

app.MapGet("/", () => Results.Ok(new { service = "incident-api", status = "running" }));

// Checks the real dependency, so a Cosmos failure turns the App Service health check red.
app.MapGet("/healthz", async (Container container, FaultState faults, ILogger<Program> logger) =>
{
    try
    {
        // The SDK retries internally; WaitAsync gives the probe a hard upper bound.
        await container.ReadContainerAsync().WaitAsync(TimeSpan.FromSeconds(5));
        return Results.Ok(new { status = "healthy", cosmos = "reachable", faults.LatencyMs, faults.CpuBurning });
    }
    catch (Exception ex)
    {
        var status = (ex as CosmosException)?.StatusCode;
        logger.LogError(ex, "Cosmos DB health check failed (status {StatusCode})", status);
        return Results.Json(
            new { status = "unhealthy", cosmos = "unreachable", cosmosStatusCode = status?.ToString(), error = ex.Message },
            statusCode: StatusCodes.Status503ServiceUnavailable);
    }
});

app.MapGet("/items", async (Container container, string? category) =>
{
    var query = category is null
        ? new QueryDefinition("SELECT TOP 50 * FROM c")
        : new QueryDefinition("SELECT TOP 50 * FROM c WHERE c.category = @category").WithParameter("@category", category);
    var results = new List<Item>();
    using var iterator = container.GetItemQueryIterator<Item>(query);
    while (iterator.HasMoreResults)
    {
        results.AddRange(await iterator.ReadNextAsync());
    }
    return Results.Ok(results);
});

app.MapGet("/items/{category}/{id}", async (Container container, string category, string id) =>
{
    try
    {
        var response = await container.ReadItemAsync<Item>(id, new PartitionKey(category));
        return Results.Ok(response.Resource);
    }
    catch (CosmosException ex) when (ex.StatusCode == HttpStatusCode.NotFound)
    {
        return Results.NotFound();
    }
});

app.MapPost("/items", async (Container container, NewItem input) =>
{
    var item = new Item(Guid.NewGuid().ToString(), input.Category, input.Name, input.Price);
    await container.CreateItemAsync(item, new PartitionKey(item.Category));
    return Results.Created($"/items/{item.Category}/{item.Id}", item);
});

var admin = app.MapGroup("/admin").AddEndpointFilter(async (context, next) =>
{
    if (string.IsNullOrEmpty(adminKey) ||
        context.HttpContext.Request.Headers["X-Admin-Key"] != adminKey)
    {
        return Results.Unauthorized();
    }
    return await next(context);
});

admin.MapGet("/faults", (FaultState faults) => Results.Ok(new { faults.CpuBurning, faults.LatencyMs }));
admin.MapPost("/cpu/{mode}", (string mode, FaultState faults) =>
{
    switch (mode)
    {
        case "on": faults.StartCpuBurn(); break;
        case "off": faults.StopCpuBurn(); break;
        default: return Results.BadRequest("Use /admin/cpu/on or /admin/cpu/off.");
    }
    return Results.Ok(new { faults.CpuBurning });
});
admin.MapPost("/latency/{ms:int}", (int ms, FaultState faults) =>
{
    faults.SetLatency(ms);
    return Results.Ok(new { faults.LatencyMs });
});

app.Run();

record Item(string Id, string Category, string Name, decimal Price);

record NewItem(string Category, string Name, decimal Price);

sealed class FaultState(ILogger<FaultState> logger)
{
    private CancellationTokenSource? _burn;
    private readonly object _gate = new();
    private int _latencyMs;

    public int LatencyMs => Volatile.Read(ref _latencyMs);

    public bool CpuBurning
    {
        get { lock (_gate) { return _burn is not null; } }
    }

    public void SetLatency(int ms)
    {
        Volatile.Write(ref _latencyMs, Math.Clamp(ms, 0, 60_000));
        logger.LogWarning("Injected request latency set to {LatencyMs} ms", LatencyMs);
    }

    public void StartCpuBurn()
    {
        lock (_gate)
        {
            if (_burn is not null) return;
            _burn = new CancellationTokenSource();
            var token = _burn.Token;
            for (var i = 0; i < Environment.ProcessorCount; i++)
            {
                new Thread(() =>
                {
                    double x = 0;
                    while (!token.IsCancellationRequested)
                    {
                        x += Math.Sqrt(Random.Shared.NextDouble());
                    }
                    GC.KeepAlive(x);
                })
                { IsBackground = true, Name = "cpu-burn" }.Start();
            }
        }
        logger.LogWarning("CPU burn started on {Threads} thread(s)", Environment.ProcessorCount);
    }

    public void StopCpuBurn()
    {
        lock (_gate)
        {
            _burn?.Cancel();
            _burn = null;
        }
        logger.LogWarning("CPU burn stopped");
    }
}
