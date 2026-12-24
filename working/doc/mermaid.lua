-- Pandoc Lua filter: render ```mermaid code blocks to PNG images using the
-- Mermaid CLI (mmdc). GitHub renders the same code blocks natively, so the
-- diagrams can be reviewed directly in the markdown sources.
--
-- Set PUPPETEER_EXECUTABLE_PATH to use a system Chromium instead of the one
-- downloaded by puppeteer.

local script_dir = PANDOC_SCRIPT_FILE:match("^(.*)[/\\]") or "."

function CodeBlock(block)
  if not block.classes:includes("mermaid") then
    return nil
  end

  local png = "mermaid-" .. pandoc.sha1(block.text) .. ".png"
  local cached = io.open(png, "rb")
  if cached then
    cached:close()
  else
    local src = png:gsub("%.png$", ".mmd")
    local f = assert(io.open(src, "w"))
    f:write(block.text)
    f:close()
    local cmd = string.format(
      'mmdc -q -p "%s/puppeteer-config.json" -b white -s 2 -i "%s" -o "%s"',
      script_dir, src, png)
    local ok = os.execute(cmd)
    os.remove(src)
    if not ok then
      error("mmdc failed: " .. cmd)
    end
  end

  -- Keep tall diagrams from filling a whole PDF page (pushes caption/text onto
  -- the next page and leaves blank pages).
  local attr = pandoc.Attr("", {}, {})
  if FORMAT:match("latex") then
    attr.attributes.height = "45%"
  end
  return pandoc.Para({ pandoc.Image({}, png, "", attr) })
end
