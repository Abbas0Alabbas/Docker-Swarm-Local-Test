using System.Security.Cryptography;
using OrderService.Models;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();
builder.Services.AddLogging(loggingBuilder =>
{
    loggingBuilder.AddConsole();
});

// Add health checks
builder.Services.AddHealthChecks();

var app = builder.Build();

// Configure the HTTP request pipeline
if (!app.Environment.IsProduction())
{
    app.UseSwagger();
    app.UseSwaggerUI(c =>
    {
        c.SwaggerEndpoint("/swagger/v1/swagger.json", "Order Service API v1");
        c.RoutePrefix = "swagger";
    });
}

app.UseHttpsRedirection();
app.UseAuthorization();

// Health check endpoint
app.MapHealthChecks("/health");

// Sample endpoints
app.MapPost(
        "/api/order",
        async (CreateOrderRequest request) =>
        {
            var catalogServiceUrl = "http://catalog-service:5000";
            using var httpClient = new HttpClient();
            var products = await Task.WhenAll(
                request.Items.Select(item =>
                    httpClient.GetFromJsonAsync<Product>(
                        new Uri($"{catalogServiceUrl}/api/product/{item.ProductId}")
                    )
                )
            );
            if (products.Any(p => p == null))
                return Results.NotFound("Some products not found");

            return Results.Ok(
                new { OrderId = Guid.NewGuid(), TotalPrice = products.Sum(p => p!.Price) }
            );
        }
    )
    .WithName("CreateOrder")
    .WithTags("Orders")
    .WithSummary("Create a new order")
    .WithDescription(
        "Creates a new order with the specified items. The service validates that all products exist in the catalog service before creating the order."
    )
    .Accepts<CreateOrderRequest>("application/json")
    .Produces<object>(StatusCodes.Status200OK)
    .Produces(StatusCodes.Status400BadRequest)
    .Produces(StatusCodes.Status404NotFound);

app.MapControllers();
app.Run();
