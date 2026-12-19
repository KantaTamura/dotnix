{ lib, pkgs }:
let
  local = command: args: { inherit command args; };
  github = pkgs.writeShellApplication {
    name = "github-mcp";
    runtimeInputs = [
      pkgs.gh
      pkgs.github-mcp-server
    ];
    text = ''
      GITHUB_PERSONAL_ACCESS_TOKEN="$(gh auth token --hostname github.com)"
      export GITHUB_PERSONAL_ACCESS_TOKEN
      exec github-mcp-server stdio
    '';
  };
in
{
  context7.url = "https://mcp.context7.com/mcp";
  deepwiki.url = "https://mcp.deepwiki.com/mcp";
  github = local (lib.getExe github) [ ];
  notion.url = "https://mcp.notion.com/mcp";
  aws-knowledge.url = "https://knowledge-mcp.global.api.aws";
  cloudflare-docs.url = "https://docs.mcp.cloudflare.com/mcp";
  firecrawl.url = "https://mcp.firecrawl.dev/v2/mcp";
  serena = local "${pkgs.uv}/bin/uvx" [
    "--python"
    "${pkgs.python313}/bin/python3"
    "--from"
    "serena-agent==2.1.0"
    "serena"
    "start-mcp-server"
    "--project-from-cwd"
    "--open-web-dashboard"
    "false"
  ];
  playwright = local (lib.getExe pkgs.playwright-mcp) [ "--isolated" ];
  chrome-devtools = local "${pkgs.nodejs}/bin/npx" [
    "--yes"
    "chrome-devtools-mcp@1.17.0"
    "--isolated"
    "--no-usage-statistics"
  ];
  terraform = local (lib.getExe pkgs.terraform-mcp-server) [ "stdio" ];
  sequential-thinking = local (lib.getExe pkgs.mcp-server-sequential-thinking) [ ];
}
