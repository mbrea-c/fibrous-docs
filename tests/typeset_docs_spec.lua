describe("typeset Markdown reference", function()
  it("documents preview ownership and the component", function()
    local found = false
    for _, entry in ipairs(require("webapp.components_ref")) do
      if entry.id == "typeset_markdown" then found = true end
    end
    assert.is_true(found)
    local text = require("webapp.md_docs").load("api/typeset.md")
    assert.truthy(text:find("use_status", 1, true))
  end)
end)
