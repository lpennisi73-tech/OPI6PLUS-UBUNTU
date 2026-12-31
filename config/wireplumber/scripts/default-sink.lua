-- BOOKWORM Sky1 — sortie audio par défaut = celle de l'écran branché (DisplayPort ou HDMI)
--
-- La sortie est annoncée par le service bookworm-sky1-audio-output (métadonnée
-- sky1.connected.audio.sink). Un choix de l'utilisateur, enregistré par WirePlumber, reste prioritaire.

local KEY = "sky1.connected.audio.sink"
-- Au-dessus des priorités fixes du DP (1500) et du HDMI (1600)
local PRIORITY = 1700

log = Log.open_topic ("s-sky1")

SimpleEventHook {
  name = "sky1/rescan-on-display-change",
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "metadata-changed" },
      Constraint { "metadata.name", "=", "default" },
      Constraint { "event.subject.key", "=", KEY },
    },
  },
  execute = function (event)
    event:get_source ():call ("schedule-rescan", "default-nodes")
  end
}:register ()

SimpleEventHook {
  name = "sky1/find-connected-sink",
  after = { "default-nodes/find-selected-default-node",
            "default-nodes/find-stored-default-node" },
  before = "default-nodes/find-best-default-node",
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "select-default-node" },
      Constraint { "default-node.type", "=", "audio.sink" },
    },
  },
  execute = function (event)
    -- choix de l'utilisateur déjà trouvé
    if event:get_data ("selected-node") then
      return
    end

    local om = event:get_source ():call ("get-object-manager", "metadata")
    local metadata = om:lookup { Constraint { "metadata.name", "=", "default" } }
    local wanted = metadata and metadata:find (0, KEY)
    local nodes = event:get_data ("available-nodes")
    nodes = nodes and nodes:parse ()
    if not wanted or not nodes then
      return
    end

    for _, props in ipairs (nodes) do
      if props ["node.name"] == wanted then
        log:info ("sortie de l'écran branché : " .. wanted)
        event:set_data ("selected-node", wanted)
        event:set_data ("selected-node-priority", PRIORITY)
        return
      end
    end
  end
}:register ()
