const fs = require('node:fs');
const path = require('node:path');
const { lauxlib, lua, lualib, to_jsstring, to_luastring } = require('fengari');
const luaparse = require('luaparse');

const addonName = 'ForeverProfessionPlanner';
const addonDirectory = process.argv[2] ? path.resolve(process.argv[2]) : path.resolve(__dirname, '..', 'addon', addonName);

// Fengari's compiled functions expose captures inherited through nested callbacks.
// Lua 5.1 allows 60 per function and does not use Lua 5.3's implicit _ENV.
function checkUpvalues(proto) {
  const captures = proto.upvalues.filter(value => to_jsstring(value.name.getstr()) !== '_ENV').length;
  if (captures > 60) {
    throw new Error('function at line ' + proto.linedefined + ' has ' + captures + ' upvalues (Lua 5.1 limit: 60)');
  }
  for (const child of proto.p) checkUpvalues(child);
}

function checkLua(file) {
  try {
    luaparse.parse(fs.readFileSync(file, 'utf8'), { luaVersion: '5.1' });
    const state = lauxlib.luaL_newstate();
    try {
      if (lauxlib.luaL_loadfile(state, to_luastring(file)) !== lua.LUA_OK) {
        throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
      }
      checkUpvalues(lua.lua_topointer(state, -1).p);
    } finally {
      lua.lua_close(state);
    }
  } catch (error) {
    throw new Error(file + ' — ' + error.message);
  }
}

function runLua(state, file) {
  const status = lauxlib.luaL_loadfile(state, to_luastring(file)) ||
    lua.lua_pcall(state, 0, 0, 0);
  if (status !== lua.LUA_OK) throw new Error(to_jsstring(lua.lua_tostring(state, -1)));
}

function runSuite(name, addonFiles) {
  const state = lauxlib.luaL_newstate();
  try {
    lualib.luaL_openlibs(state);
    lua.lua_createtable(state, addonFiles.length, 0);
    for (const [index, file] of addonFiles.entries()) {
      lua.lua_pushstring(state, to_luastring(file));
      lua.lua_rawseti(state, -2, index + 1);
    }
    lua.lua_setglobal(state, to_luastring('FPT_ADDON_FILES'));

    runLua(state, path.join(__dirname, 'wow-mock.lua'));
    runLua(state, path.join(__dirname, name));
  } finally {
    lua.lua_close(state);
  }
}

try {
  const manifestPath = [addonName + '_Forever.toc', addonName + '.toc']
    .map(name => path.join(addonDirectory, name)).find(file => fs.existsSync(file));
  if (!manifestPath) throw new Error('No Forever addon TOC in ' + addonDirectory);
  const manifest = fs.readFileSync(manifestPath, 'utf8');
  const addonFiles = manifest.split(/\r?\n/)
    .map(line => line.trim())
    .filter(line => line && !line.startsWith('#'))
    .map(line => path.join(addonDirectory, line.replaceAll('\\', '/')));
  if (!addonFiles.length) throw new Error('The addon TOC has no load entries.');
  for (const file of addonFiles) checkLua(file);
  console.log('PASS Lua 5.1 syntax and upvalue limits for ' + addonFiles.length + ' TOC entries');
  for (const name of ['prices.lua', 'quotes.lua', 'planner.lua', 'reopen.lua', 'cost-display.lua', 'icons.lua', 'item-hovers.lua', 'guide-paths.lua', 'enchanting-finish.lua', 'path-titles.lua', 'guide-layout.lua', 'acquisition-data.lua', 'learning-sources.lua', 'location-guidance.lua', 'rank-pins.lua', 'legacy-rank.lua', 'craft-times.lua', 'active-craft.lua', 'craft-history.lua']) runSuite(name, addonFiles);
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
