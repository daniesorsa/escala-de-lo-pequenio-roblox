--!strict
-- CleanupStack.luau
-- Utilidad determinista tipo Maid/Trove sin fugas de memoria para instancias, conexiones, tweens y callbacks.

export type CleanupStackImpl = {
	__index: CleanupStackImpl,
	new: () -> CleanupStack,
	addInstance: <T>(self: CleanupStack, inst: T & Instance) -> T,
	addConnection: (self: CleanupStack, conn: RBXScriptConnection) -> RBXScriptConnection,
	addTween: (self: CleanupStack, tween: Tween) -> Tween,
	addThread: (self: CleanupStack, co: thread) -> thread,
	addCallback: (self: CleanupStack, fn: () -> ()) -> (),
	cleanup: (self: CleanupStack) -> (),
	destroy: (self: CleanupStack) -> (),
}

type CleanupData = {
	_instances: { Instance },
	_connections: { RBXScriptConnection },
	_tweens: { Tween },
	_threads: { thread },
	_callbacks: { () -> () },
}

export type CleanupStack = typeof(setmetatable({} :: CleanupData, {} :: CleanupStackImpl))

local CleanupStack = {} :: CleanupStackImpl
CleanupStack.__index = CleanupStack

function CleanupStack.new(): CleanupStack
	local data: CleanupData = {
		_instances = {},
		_connections = {},
		_tweens = {},
		_threads = {},
		_callbacks = {},
	}
	return setmetatable(data, CleanupStack)
end

function CleanupStack.addInstance<T>(self: CleanupStack, inst: T & Instance): T
	table.insert(self._instances, inst)
	return inst
end

function CleanupStack.addConnection(self: CleanupStack, conn: RBXScriptConnection): RBXScriptConnection
	table.insert(self._connections, conn)
	return conn
end

function CleanupStack.addTween(self: CleanupStack, tween: Tween): Tween
	table.insert(self._tweens, tween)
	return tween
end

function CleanupStack.addThread(self: CleanupStack, co: thread): thread
	table.insert(self._threads, co)
	return co
end

function CleanupStack.addCallback(self: CleanupStack, fn: () -> ()): ()
	table.insert(self._callbacks, fn)
end

function CleanupStack.cleanup(self: CleanupStack): ()
	for i = #self._connections, 1, -1 do
		local conn = self._connections[i]
		if conn.Connected then
			conn:Disconnect()
		end
		self._connections[i] = nil
	end

	for i = #self._tweens, 1, -1 do
		local tw = self._tweens[i]
		pcall(function()
			tw:Cancel()
		end)
		self._tweens[i] = nil
	end

	for i = #self._threads, 1, -1 do
		local co = self._threads[i]
		if coroutine.status(co) ~= "dead" then
			pcall(task.cancel, co)
		end
		self._threads[i] = nil
	end

	for i = #self._callbacks, 1, -1 do
		local fn = self._callbacks[i]
		self._callbacks[i] = nil
		pcall(fn)
	end

	for i = #self._instances, 1, -1 do
		local inst = self._instances[i]
		self._instances[i] = nil
		if inst.Parent ~= nil then
			pcall(function()
				inst:Destroy()
			end)
		end
	end
end

function CleanupStack.destroy(self: CleanupStack): ()
	self:cleanup()
end

return CleanupStack
