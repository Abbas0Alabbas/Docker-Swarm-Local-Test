using System.Security.Cryptography;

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
        c.SwaggerEndpoint("/swagger/v1/swagger.json", "Catalog Service API v1");
        c.RoutePrefix = "swagger";
    });
}

app.UseHttpsRedirection();
app.UseAuthorization();

// Health check endpoint
app.MapHealthChecks("/health");

// Sample endpoints
app.MapGet(
        "/api/product/{id}",
        async (string id) =>
        {
            return Results.Ok(
                new
                {
                    Id = id,
                    Name = $"Product {id}",
                    Price = 100 - RandomNumberGenerator.GetInt32(1, 100),
                }
            );
        }
    )
    .WithName("GetProduct")
    .WithTags("Products")
    .WithSummary("Get product by ID")
    .WithDescription("Retrieves product information including name and price by product ID")
    .Produces<object>(StatusCodes.Status200OK)
    .Produces(StatusCodes.Status404NotFound);

app.MapControllers();

app.Run();
