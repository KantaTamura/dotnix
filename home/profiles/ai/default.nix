{ ... }:
{
  imports = [ ../../modules/ai ];
  dotnix.ai.common = {
    skills = [
      "japanese-tech-writing"
      "frontend-design"
      "canvas-design"
      "theme-factory"
      "slidev"
      "web-design-guidelines"
      "commit-changes"
      "desktop-notify"
      "devicetree-bindings"
      "review-nda"
      "test-zephyr-device-driver"
      "write-estimate-spec"
      "write-space-cubics-product-manual"
      "gh-stack"
      "systematic-debugging"
      "test-driven-development"
      "verification-before-completion"
      "gh-address-comments"
      "gh-fix-ci"
      "differential-review"
      "terraform-style-guide"

      "cloudflare"
      "agents-sdk"
      "cloudflare-email-service"
      "cloudflare-one"
      "cloudflare-one-migrations"
      "durable-objects"
      "sandbox-stable"
      "turnstile-spin"
      "web-perf"
      "workers-best-practices"
      "wrangler"
    ];
    mcp = [
      "context7"
      "deepwiki"
      "serena"
      "github"
      "playwright"
      "notion"
      "aws-knowledge"
      "cloudflare-docs"
      "chrome-devtools"
    ];
  };
}
