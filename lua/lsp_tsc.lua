-- Native TypeScript (tsc 7+, the Go compiler) resolution.
-- Only a tsc whose major version is >= 7 speaks the hidden `--lsp --stdio`
-- protocol; a TS<=6 `tsc` (the old JS compiler) breaks on it, so every
-- candidate is version-gated before use.

local M = {}

local function major_at_least_7(version)
	local major = tonumber((version or ""):match("^(%d+)"))
	return major ~= nil and major >= 7
end

local function typescript_version(package_json)
	local ok, pkg = pcall(function()
		return vim.json.decode(vim.fn.readblob(package_json))
	end)
	return ok and pkg.name == "typescript" and pkg.version or nil
end

-- Local tsc: read <root>/node_modules/typescript/package.json (no spawn).
local function local_native_tsc(root_dir)
	local bin = vim.fs.joinpath(root_dir, "node_modules/.bin/tsc")
	local version = typescript_version(vim.fs.joinpath(root_dir, "node_modules/typescript/package.json"))
	return vim.fn.executable(bin) == 1 and major_at_least_7(version) and bin or nil
end

-- Global tsc: PATH usually links into the package (npm, bun), so its
-- package.json answers; only shims (mise, volta) cost a `tsc --version` spawn.
-- Either way it's checked once per session; false once found lacking.
local global_tsc

local function global_native_tsc()
	if global_tsc == nil then
		local bin = vim.fn.exepath("tsc")
		local real = vim.uv.fs_realpath(bin)
		local version = real and typescript_version(vim.fs.joinpath(vim.fs.dirname(vim.fs.dirname(real)), "package.json"))
		if real and not version then
			local out = vim.system({ bin, "--version" }, { text = true }):wait()
			version = out.code == 0 and out.stdout:match("(%d[%d.]*)") or nil
		end
		global_tsc = major_at_least_7(version) and bin or false
	end
	return global_tsc or nil
end

-- root_dir -> tsc path, or false when none qualifies. root_dir and cmd both
-- resolve, so the second call is free and cmd runs exactly what root_dir approved.
local resolved = {}

-- Resolve a native tsc (>= 7) for a project root: local bin first, then the
-- global tsc on PATH. Pass nil root_dir to check the global only.
-- Returns the tsc path or nil when none qualifies.
function M.resolve(root_dir)
	if not root_dir then
		return global_native_tsc()
	end

	if resolved[root_dir] == nil then
		resolved[root_dir] = local_native_tsc(root_dir) or global_native_tsc() or false
	end
	return resolved[root_dir] or nil
end

return M
