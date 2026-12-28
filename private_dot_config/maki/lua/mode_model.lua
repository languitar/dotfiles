-- Plan/build mode each get their own model. Adjust the specs here if the
-- model ids differ from what /model lists.
local PLAN_MODEL = "opencode-go/glm-5.3"
local BUILD_MODEL = "opencode-go/glm-5.3-flash"

local function enforce(session_id)
  local snap, err = maki.session.read(session_id and { session = session_id } or nil)
  if not snap then
    maki.log.warn("mode_model: session.read failed: " .. tostring(err))
    return
  end
  local want = snap.mode == "plan" and PLAN_MODEL or BUILD_MODEL
  local cur = maki.model.get()
  if not cur then
    maki.log.warn("mode_model: model.get failed: " .. tostring(err))
  elseif cur.spec ~= want then
    local _, set_err = maki.model.set({ spec = want })
    if set_err then
      maki.log.warn("mode_model: model.set failed: " .. tostring(set_err))
    end
  end
end

maki.keymap.set("i", "<Tab>", function(ev)
  local snap = maki.session.read()
  if not snap then
    ev.fallback()
    return
  end
  if snap.mode == "plan" then
    maki.session.set_mode("build")
  else
    maki.session.set_mode("plan")
  end
  enforce()
end, { desc = "Toggle plan/build and pick the matching model" })

maki.api.create_autocmd("TurnStart", {
  callback = function(ev)
    local sid = ev.data and ev.data.session_id
    local focused = maki.session.current()
    if sid and focused and sid ~= focused then
      return
    end
    enforce(sid)
  end,
})
