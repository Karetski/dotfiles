# Codex sends each footer snapshot as a resources/read request over stdio.
def footer_uri: "ui://dotfiles-statusline/footer";

def compact_tokens:
  if . >= 1000000 then "\(((. / 100000) | round) / 10)M"
  elif . >= 1000 then "\((. / 1000) | floor)k"
  else tostring end;

def working_directory:
  if . == "/" then .
  else split("/") | map(select(length > 0)) | .[-2:] | join("/")
  end;

def clean_text: gsub("[\u0000-\u001f\u007f-\u009f]"; "");

def context_label:
  ((.context_window_size | numbers | select(. > 0)) // null) as $window
  | ((.used_tokens | numbers | select(. >= 0)) // null) as $used
  | if $used != null and $window != null then
      "ctx:\($used | compact_tokens)/\($window | compact_tokens) (\(($used * 100 / $window) | round)%)"
    elif $window != null then "ctx:\($window | compact_tokens) window"
    elif $used != null then "ctx:\($used | compact_tokens) used"
    else null end;

def reset_countdown:
  numbers | floor - (now | floor)
  | if . <= 0 then "now"
    elif . < 3600 then "\((. / 60) | floor)m"
    else "\((. / 3600) | floor)h\(((. % 3600) / 60) | floor)m" end;

def five_hour_labels:
  [first(
    .rate_limits[]?
    | select(.limit_id == "codex")
    | (.primary_limit, .secondary_limit)
    | select(.window_minutes == 300 and (.used_percent | type == "number"))
  )
  | "5h:\(.used_percent | [0, round, 100] | sort | .[1])%", (.resets_at | reset_countdown)];

def render:
  .thread as $thread
  | [
      ($thread.workspace.cwd // "" | working_directory | clean_text),
      ($thread.model | [.display_name // .id, .reasoning_level, (.service_tier_display_name // "" | ascii_downcase)]
        | map(select(. != null and . != "")) | join(" ") | clean_text),
      ($thread.usage.context | context_label)
    ]
    + (.account | five_hour_labels)
  | map(select(. != null and . != ""))
  | if length == 0 then null else join(" · ") end;

def respond:
  if .method == "initialize" then
    {result: {
      protocolVersion: "2025-06-18",
      capabilities: {tools: {}, resources: {}},
      serverInfo: {name: "dotfiles-statusline", version: "1"}
    }}
  elif .method == "ping" then {result: {}}
  elif .method == "tools/list" then
    {result: {tools: [{
      name: "statusline",
      title: "Dotfiles status line",
      description: "Format the Codex terminal footer.",
      inputSchema: {type: "object"},
      _meta: {"openai/ui": {entrypoints: [{type: "statusline", resourceUri: footer_uri}]}}
    }]}}
  elif .method == "tools/call" and .params.name == "statusline" then
    {result: {content: [{type: "text", text: "Codex renders this provider in the terminal footer."}]}}
  elif .method == "resources/list" then
    {result: {resources: [{name: "footer", uri: footer_uri, mimeType: "application/json"}]}}
  elif .method == "resources/templates/list" then {result: {resourceTemplates: []}}
  elif .method == "resources/read" and .params.uri == footer_uri then
    {result: {contents: [{
      uri: footer_uri,
      mimeType: "application/json",
      text: (.params._meta["com.openai/codex-statusline-state"] | render | tojson)
    }]}}
  elif .method == "resources/read" then
    {error: {code: -32602, message: "Unknown resource URI"}}
  else
    {error: {code: -32601, message: "Method not found"}}
  end;

inputs
| (try {request: fromjson} catch {})
| if has("request") | not then
    {jsonrpc: "2.0", id: null, error: {code: -32700, message: "Parse error"}}
  elif (.request | type != "object" or (.method | type) != "string") then
    {jsonrpc: "2.0", id: null, error: {code: -32600, message: "Invalid request"}}
  else .request | select(has("id")) | {jsonrpc: "2.0", id} + respond
  end
