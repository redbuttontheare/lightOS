return {
    name = "computer",
    type = "computer",
    protected = true,

    properties = {
        label = {
            get = function()
                return os.getComputerLabel()
            end,
            set = function(_, label)
                if type(label) ~= "string" then
                    error("Computer label must be a string.")
                end
                os.setComputerLabel(label)
            end
        },

        id = {
            get = function()
                return os.getComputerID()
            end
        }
    },

    methods = {
        shutdown = function()
            os.shutdown()
        end,
        reboot = function()
            os.reboot()
        end
    },

    init = function(node)
        node.state.initialized = true
    end
}
