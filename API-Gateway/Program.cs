using Ocelot.DependencyInjection;
using Ocelot.Middleware;

var builder = WebApplication.CreateBuilder(args);

// Add configuration
var configuration = builder.Configuration;
configuration.AddJsonFile("ocelot.json", optional: false, reloadOnChange: true);

// Add services to the container
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();

// Add Swagger for Ocelot
builder.Services.AddSwaggerForOcelot(configuration);

// Add Ocelot (required - without this, UseOcelot() will fail)
builder.Services.AddOcelot(configuration);

var app = builder.Build();

// Configure the HTTP request pipeline
// Use SwaggerForOcelot UI (must be before Ocelot middleware)
if (!app.Environment.IsProduction())
{
    app.UseSwaggerForOcelotUI(opt =>
    {
        opt.PathToSwaggerGenerator = "/swagger/docs";
        //opt.DownstreamSwaggerEndPointBasePath = "/swagger/docs";
    });
}

// Use Ocelot middleware
await app.UseOcelot();

app.UseHttpsRedirection();
app.UseAuthorization();

app.MapControllers();

app.Run();
