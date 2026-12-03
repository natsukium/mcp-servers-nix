{ mkServerModule, ... }:
{
  imports = [
    (mkServerModule {
      name = "webrouter";
      packageName = "webrouter-mcp";
    })
  ];
}
