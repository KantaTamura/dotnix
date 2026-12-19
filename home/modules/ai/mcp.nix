{
  lib,
  enabled,
  servers,
  common,
}:
let
  extra = client: lib.getAttrs (lib.subtractLists common enabled.${client}.mcp) servers;
  # The CLI packages are already installed by the host or CLI profile.
  clientOptions = {
    enable = true;
    package = null;
    mutableSettings = true;
    enableMcpIntegration = true;
  };
in
{
  programs = {
    mcp = {
      enable = true;
      servers = lib.getAttrs common servers;
    };
    codex = clientOptions // {
      settings.mcp_servers = extra "codex";
    };
    claude-code = clientOptions // {
      mcpServers = extra "claude";
    };
    antigravity-cli = clientOptions // {
      mcpServers = extra "antigravity";
    };
    opencode = clientOptions // {
      settings.mcp = lib.mapAttrs (
        _: server:
        if server ? url then
          server // { type = "remote"; }
        else
          {
            type = "local";
            command = [ server.command ] ++ server.args;
          }
      ) (extra "opencode");
    };
  };
}
