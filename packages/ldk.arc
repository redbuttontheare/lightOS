LARC-RLE
ldk:
 .var/ldk/ldk.cfg:
  ver=3.0
  gelaxy_included=true
  lightos_api_inclded=true
  lua-tools_included=false
  lengine_included=false
  lweb_included=false
  light_ver=1.0
  
 .var/light/include/hello.lh:
  // hello.lh
  void print_hello(char* name) {
 printf("Hello, %s!\n", name);
  }
  
 .var/light/lib/Net.ll:
  public class Downloader {
 public static bool Get(string url, string savePath) {

 string uniqueId = tostring(os.epoch("utc"));

 string sep = "?";

 if (string.find(url, "?", 1, true) != null) {
 sep = "&";

 }

 string fullUrl = url + sep + "nocache=" + uniqueId;
  

 var headers = { ["Cache-Control"] = "no-cache, no-store, must-revalidate", ["Pragma"] = "no-cache", ["Expires"] = "0", ["User-Agent"] = "ComputerCraft-lightOS-" + uniqueId };

 var response = http.get({ url = fullUrl, headers = headers });
  

 if (response == null) {
 return false;

 }
  

 string code = response.readAll();

 response.close();
  

 var f = fs.open(savePath, "w");

 if (f == null) {
 return false;

 }
  

 f.write(code);

 f.close();
  

 return true;
 }
  }
  
 .var/light/lib/System.ll:
  public class Console {
 public static void WriteLine(string text) {

 if (text == null) {
 print("");

 } else {
 print(tostring(text));

 }
 }
  
 public static void Write(string text) {

 if (text != null) {
 write(tostring(text));

 }
 }
  
 public static string ReadLine() {

 return read();
 }
  
 public static void Clear() {

 term.clear();

 term.setCursorPos(1, 1);
 }
  
 public static void SetForegroundColor(int color) {

 if (term.isColor()) {
 term.setTextColor(color);

 }
 }
  
 public static void SetBackgroundColor(int color) {

 if (term.isColor()) {
 term.setBackgroundColor(color);

 }
 }
  
 public static void ResetColor() {

 if (term.isColor()) {
 term.setTextColor(colors.white);
 term.setBackgroundColor(colors.black);

 }
 }
  }
  
  public class Math {
 public static float PI = 3.141592653589793;
 public static float E = 2.718281828459045;
  
 public static float Abs(float x) {

 return math.abs(x);
 }
  
 public static float Sqrt(float x) {

 return math.sqrt(x);
 }
  
 public static float Sin(float x) {

 return math.sin(x);
 }
  
 public static float Cos(float x) {

 return math.cos(x);
 }
  
 public static float Tan(float x) {

 return math.tan(x);
 }
  
 public static float Floor(float x) {

 return math.floor(x);
 }
  
 public static float Ceiling(float x) {

 return math.ceil(x);
 }
  
 public static float Round(float x) {

 return math.floor(x + 0.5);
 }
  
 public static float Max(float a, float b) {

 return math.max(a, b);
 }
  
 public static float Min(float a, float b) {

 return math.min(a, b);
 }
  
 public static float Pow(float x, float y) {

 return x ^ y;
 }
  
 public static float Clamp(float val, float minVal, float maxVal) {

 if (val < minVal) {
 return minVal;

 }

 if (val > maxVal) {
 return maxVal;

 }

 return val;
 }
  }
  
  public class Random {
 public Random() {

 math.randomseed(os.epoch("utc"));
 }
  
 public int Next(int minVal, int maxVal) {

 if (maxVal == null) {
 if (minVal == null) {
 return math.random(0, 2147483647);
 }
 return math.random(0, minVal - 1);

 }

 return math.random(minVal, maxVal - 1);
 }
  
 public float NextDouble() {

 return math.random();
 }
  }
  
  public class Convert {
 public static int ToInt32(string val) {

 if (val == null) {
 return 0;

 }

 if (type(val) == "boolean") {
 if (val) {
 return 1;
 }
 return 0;

 }

 float num = tonumber(val);

 if (num == null) {
 return 0;

 }

 return math.floor(num);
 }
  
 public static float ToDouble(string val) {

 if (val == null) {
 return 0.0;

 }

 float num = tonumber(val);

 if (num == null) {
 return 0.0;

 }

 return num;
 }
  
 public static string ToString(var val) {

 if (val == null) {
 return "";

 }

 return tostring(val);
 }
  
 public static bool ToBoolean(var val) {

 if (val == null || val == false || val == 0 || val == "" || val == "false" || val == "False") {
 return false;

 }

 return true;
 }
  }
  
  public class Environment {
 public static string CurrentDirectory() {

 if (shell != null) {
 return shell.dir();

 }

 return "/";
 }
  
 public static void SetCurrentDirectory(string path) {

 if (shell != null && fs.exists(path) && fs.isDir(path)) {
 shell.setDir(path);

 }
 }
  
 public static void Exit(int code) {

 if (code != null && code != 0) {
 printError("Process exited with code " .. tostring(code));

 }

 error("", 0);
 }
  
 public static int TickCount() {

 return os.epoch("utc");
 }
  
 public static void Sleep(int milliseconds) {

 sleep(milliseconds / 1000);
 }
  }
  
  public class Path {
 public static string Combine(string path1, string path2) {

 return fs.combine(path1, path2);
 }
  
 public static string GetFileName(string path) {

 return fs.getName(path);
 }
  
 public static string GetDirectoryName(string path) {

 return fs.getDir(path);
 }
  
 public static string GetExtension(string path) {

 string name = fs.getName(path);

 string ext = string.match(name, "(%.[^%.]+)$");

 if (ext == null) {
 return "";

 }

 return ext;
 }
  }
  
  public class Directory {
 public static bool Exists(string path) {

 return fs.exists(path) && fs.isDir(path);
 }
  
 public static void CreateDirectory(string path) {

 if (!fs.exists(path)) {
 fs.makeDir(path);

 }
 }
  
 public static void Delete(string path) {

 if (fs.exists(path) && fs.isDir(path)) {
 fs.delete(path);

 }
 }
  
 public static void Move(string sourceDir, string destDir) {

 if (fs.exists(sourceDir) && fs.isDir(sourceDir)) {
 fs.move(sourceDir, destDir);

 }
 }
  
 public static var GetFiles(string path) {

 var result = {};

 if (!fs.exists(path) || !fs.isDir(path)) {
 return result;

 }

 var items = fs.list(path);

 for (int i = 1; i <= #items; i++) {
 string fullPath = fs.combine(path, items[i]);
 if (!fs.isDir(fullPath)) {
 table.insert(result, fullPath);
 }

 }

 return result;
 }
  
 public static var GetDirectories(string path) {

 var result = {};

 if (!fs.exists(path) || !fs.isDir(path)) {
 return result;

 }

 var items = fs.list(path);

 for (int i = 1; i <= #items; i++) {
 string fullPath = fs.combine(path, items[i]);
 if (fs.isDir(fullPath)) {
 table.insert(result, fullPath);
 }

 }

 return result;
 }
  
 public static var GetFileSystemEntries(string path) {

 var result = {};

 if (!fs.exists(path) || !fs.isDir(path)) {
 return result;

 }

 var items = fs.list(path);

 for (int i = 1; i <= #items; i++) {
 table.insert(result, fs.combine(path, items[i]));

 }

 return result;
 }
  }
  
  public class File {
 public static bool Exists(string path) {

 return fs.exists(path) && !fs.isDir(path);
 }
  
 public static string ReadAllText(string path) {

 if (!fs.exists(path) || fs.isDir(path)) {
 return null;

 }

 var f = fs.open(path, "r");

 if (f == null) {
 return null;

 }

 string content = f.readAll();

 f.close();

 return content;
 }
  
 public static bool WriteAllText(string path, string content) {

 string dir = fs.getDir(path);

 if (dir != "" && !fs.exists(dir)) {
 fs.makeDir(dir);

 }

 var f = fs.open(path, "w");

 if (f == null) {
 return false;

 }

 f.write(content);

 f.close();

 return true;
 }
  
 public static bool AppendAllText(string path, string content) {

 string dir = fs.getDir(path);

 if (dir != "" && !fs.exists(dir)) {
 fs.makeDir(dir);

 }

 var f = fs.open(path, "a");

 if (f == null) {
 return false;

 }

 f.write(content);

 f.close();

 return true;
 }
  
 public static void Copy(string sourceFile, string destFile, bool overwrite) {

 if (!fs.exists(sourceFile) || fs.isDir(sourceFile)) {
 return;

 }

 if (fs.exists(destFile)) {
 if (overwrite) {
 fs.delete(destFile);
 } else {
 return;
 }

 }

 fs.copy(sourceFile, destFile);
 }
  
 public static void Move(string sourceFile, string destFile) {

 if (fs.exists(sourceFile) && !fs.isDir(sourceFile)) {
 fs.move(sourceFile, destFile);

 }
 }
  
 public static void Delete(string path) {

 if (fs.exists(path) && !fs.isDir(path)) {
 fs.delete(path);

 }
 }
  }
 bin/ldk:
  local lapi = dofile("/lib/lapi.lua")
  local cfg = lapi.loadConfig("/.var/ldk/ldk.cfg")
  local ver = cfg.ver
  local args = { ... }
  
  local subcommand = args[1]
  
  if subcommand == "ver" then
 print("lightOS developement kit v" .. ver)
  elseif subcommand == "help" then
 print("lightOS developement kit:")
 print("  ldk ver - shows version")
 print("  ldk help - show this window")
  end
 bin/light:
  local args = {...}
  if #args < 1 then
 print("Usage: light <input.lc> [output]")
 return
  end
  
  local curDir = shell and shell.dir() or ""
  local function resolvePath(p)
 if p:sub(1, 1) == "/" then return p end
 return fs.combine(curDir, p)
  end
  
  local inputPath = resolvePath(args[1])
  local outputPath = args[2] and resolvePath(args[2]) or (inputPath:gsub("%.[^%.]+$", "") .. ".lua")
  
  if not fs.exists(inputPath) then
 printError("Error: File not found -> " .. inputPath)
 return
  end
  
  local function readFile(path)
 local f = fs.open(path, "r")
 if not f then return nil end
 local content = f.readAll()
 f.close()
 return content
  end
  
  local embeddedAssets = {}
  local hasCompileError = false
  local SYS_INC_DIR = "/.var/light/include/"
  
  -- Parse C typed arguments: "(int a, char* msg)" -> "a, msg"
  local function parseArgs(rawArgs)
 local trimmed = rawArgs:match("^%s*(.-)%s*$")
 if trimmed == "" or trimmed == "void" then

 return ""
 end
 local cleanArgs = {}
 for arg in trimmed:gmatch("[^,]+") do

 local argName = arg:match("([%w_]+)%s*%[?%s*%]?%s*$")

 if argName then
 table.insert(cleanArgs, argName)

 end
 end
 return table.concat(cleanArgs, ", ")
  end
  
  -- Protect string and char literals before operator replacement
  local function protectStrings(str)
 local strings = {}
 local out = {}
 local i = 1
 local len = #str
  
 while i <= len do

 local c = str:sub(i, i)

 if c == '"' or c == "'" then
 local quote = c
 local j = i + 1
 while j <= len do
 local cj = str:sub(j, j)
 if cj == "\\" then
 j = j + 2
 elseif cj == quote then
 break
 else
 j = j + 1
 end
 end
 local lit = str:sub(i, j)
 table.insert(strings, lit)
 table.insert(out, "\1STR" .. #strings .. "\2")
 i = j + 1

 else
 table.insert(out, c)
 i = i + 1

 end
 end
  
 return table.concat(out), strings
  end
  
  local function restoreStrings(str, strings)
 return (str:gsub("\1STR(%d+)\2", function(idx)

 return strings[tonumber(idx)] or ""
 end))
  end
  
  -- Transform C-like statements and expressions into Lua
  local function transformStatement(stmt)
 local safe, strings = protectStrings(stmt)
  
 -- Strip comments and trailing semicolons
 safe = safe:gsub("//.*$", "")
 safe = safe:gsub(";%s*$", "")
  
 -- Standard C I/O shortcuts
 safe = safe:gsub("%f[%w_]printf%s*%(", "write(string.format(")
 if safe:find("write%(string%.format%(") then

 safe = safe .. ")"
 end
 safe = safe:gsub("%f[%w_]puts%s*%(", "print(")
  
 -- Struct pointer member access: ptr->field -> ptr.field
 safe = safe:gsub("%->", ".")
  
 -- Logical & comparison operators (!=, &&, ||, !)
 safe = safe:gsub("!=", "__NEQ__")
 safe = safe:gsub("&&", " and ")
 safe = safe:gsub("||", " or ")
 safe = safe:gsub("!", "not ")
 safe = safe:gsub("__NEQ__", "~=")
  
 -- Compound assignments & increment/decrement: x += 5, i++, i--
 local incVar = safe:match("^%s*([%w_%.]+)%s*%+%+%s*$")
 if incVar then

 safe = incVar .. " = " .. incVar .. " + 1"
 end
 local decVar = safe:match("^%s*([%w_%.]+)%s*%-%-%s*$")
 if decVar then

 safe = decVar .. " = " .. decVar .. " - 1"
 end
 safe = safe:gsub("^%s*([%w_%.]+)%s*([%+%-*/])=%s*(.+)$", "%1 = %1 %2 (%3)")
  
 -- C typed variable declarations:
 -- Supports: int x = 5; char* name = "hi"; struct Player p = { ... }; const float PI = 3.14;
 local declRest = safe:match("^%s*const%s+[%w_]+%s*[%*%s]+([%w_]+%s*=.*)$")
 if not declRest then

 declRest = safe:match("^%s*struct%s+[%w_]+%s*[%*%s]+([%w_]+%s*=.*)$")
 end
 if not declRest then

 local dtype, rest = safe:match("^%s*([%w_]+)%s*[%*%s]+([%w_]+%s*,.-=.*)$")

 if not dtype then
 dtype, rest = safe:match("^%s*([%w_]+)%s*[%*%s]+([%w_]+%s*=.*)$")

 end

 local cTypes = {
 int = true, float = true, double = true, char = true,
 bool = true, void = true, long = true, short = true,
 unsigned = true, size_t = true, auto = true, var = true

 }

 if dtype and cTypes[dtype] then
 declRest = rest

 end
 end
  
 if declRest then

 safe = "local " .. declRest
 else

 -- Uninitialized C variable declaration: int x; -> local x = nil

 local uType, uName = safe:match("^%s*([%w_]+)%s*[%*%s]+([%w_]+)%s*$")

 local cTypes = {
 int = true, float = true, double = true, char = true,
 bool = true, long = true, short = true, unsigned = true, size_t = true

 }

 if uType and cTypes[uType] and uName then
 safe = "local " .. uName .. " = nil"

 end
 end
  
 -- NULL / true / false
 safe = safe:gsub("%f[%w_]NULL%f[^%w_]", "nil")
 safe = safe:gsub("%f[%w_]null%f[^%w_]", "nil")
  
 return restoreStrings(safe, strings)
  end
  
  -- Resolve header/source file from /.var/light/include/
  local function resolveInclude(target, baseDir, isSystem)
 if not isSystem then

 local localPath = target:sub(1, 1) == "/" and target or fs.combine(baseDir, target)

 if fs.exists(localPath) and not fs.isDir(localPath) then
 return localPath

 end
 end
 local candidates = {

 fs.combine(SYS_INC_DIR, target),

 fs.combine(SYS_INC_DIR, target .. ".lh"),

 fs.combine(SYS_INC_DIR, target .. ".lc"),

 fs.combine(SYS_INC_DIR, target .. ".h")
 }
 for _, path in ipairs(candidates) do

 if fs.exists(path) and not fs.isDir(path) then
 return path

 end
 end
 return nil
  end
  
  -- Transpile C-like syntax to Lua
  local function transpile(source, isHeader, baseDir)
 local lines = {}
 for line in (source .. "\n"):gmatch("(.-)\r?\n") do

 table.insert(lines, line)
 end
  
 local out = {}
 local exports = {}
 local blockStack = {} -- tracks "struct", "func", "control", "table"
 local currentStruct = nil
 local structFields = {}
 local defines = {}
  
 for lineNum, line in ipairs(lines) do

 if hasCompileError then return nil end

 local trimmed = line:match("^%s*(.-)%s*$")
  

 -- Apply #define macros (outside strings)

 if not trimmed:match("^#define%s+") then
 local safeLine, strs = protectStrings(trimmed)
 for k, v in pairs(defines) do
 safeLine = safeLine:gsub("%f[%w_]" .. k .. "%f[^%w_]", v)
 end
 trimmed = restoreStrings(safeLine, strs)

 end
  

 -- 1. Preprocessor: #define NAME VALUE

 if trimmed:match("^#define%s+") then
 local macroName, macroVal = trimmed:match("^#define%s+([%w_]+)%s+(.+)$")
 if macroName and macroVal then
 defines[macroName] = transformStatement(macroVal)
 if not isHeader then
 table.insert(out, string.format("local %s = %s", macroName, defines[macroName]))
 end
 end
  

 -- 2. Preprocessor: #embed "file.ext" as var_name (embeds raw asset)

 elseif trimmed:match('^#embed%s+"') then
 local assetFile, alias = trimmed:match('^#embed%s+"([^"]+)"%s+as%s+([%w_]+)%s*;?$')
 if not assetFile then
 assetFile = trimmed:match('^#embed%s+"([^"]+)"%s*;?$')
 alias = assetFile and fs.getName(assetFile):gsub("[^%w_]", "_")
 end
 if assetFile and alias then
 local fullAssetPath = assetFile:sub(1, 1) == "/" and assetFile or fs.combine(baseDir, assetFile)
 local rawContent = readFile(fullAssetPath)
 if not rawContent then
 printError(string.format("Preprocessor Error (line %d): Failed to embed '%s'", lineNum, fullAssetPath))
 hasCompileError = true
 return nil
 end
 local assetKey = fs.getName(assetFile)
 embeddedAssets[assetKey] = { type = "raw", data = rawContent }
 table.insert(out, string.format('local %s = __requireAsset("%s")', alias, assetKey))
 else
 printError(string.format("Syntax Error (line %d): Invalid #embed directive", lineNum))
 hasCompileError = true
 return nil
 end
  

 -- 3. Preprocessor: #include "file.lh" or #include <stdio.lh>

 elseif trimmed:match("^#include%s+") then
 local target = trimmed:match('^#include%s+"([^"]+)"')
 local isSystem = false
 if not target then
 target = trimmed:match("^#include%s+<([^>]+)>")
 isSystem = true
 end
 if target then
 local incPath = resolveInclude(target, baseDir, isSystem)
 if not incPath then
 printError(string.format("Include Error (line %d): Header '%s' not found", lineNum, target))
 hasCompileError = true
 return nil
 end
 local incContent = readFile(incPath)
 if not incContent then
 printError(string.format("Include Error (line %d): Cannot read '%s'", lineNum, incPath))
 hasCompileError = true
 return nil
 end
 local compiledHeader = transpile(incContent, true, fs.getDir(incPath))
 if hasCompileError then return nil end
 table.insert(out, "-- Begin include: " .. target)
 table.insert(out, compiledHeader)
 table.insert(out, "-- End include: " .. target)
 else
 printError(string.format("Syntax Error (line %d): Invalid #include directive", lineNum))
 hasCompileError = true
 return nil
 end
  

 -- 4. Single-line comments // -> --

 elseif trimmed:match("^//") then
 table.insert(out, (line:gsub("//", "--", 1)))
  

 -- 5. Struct declaration: struct Player {

 elseif trimmed:match("^struct%s+([%w_]+)%s*{") then
 local structName = trimmed:match("^struct%s+([%w_]+)%s*{")
 currentStruct = structName
 structFields = {}
 table.insert(blockStack, "struct")
 table.insert(out, string.format("local %s = {}", structName))
  

 -- 6. Struct field inside struct { ... }

 elseif currentStruct and blockStack[#blockStack] == "struct" and not trimmed:find("%(") and trimmed ~= "}" then
 local fName, fVal = trimmed:match("^[%w_%*%s]+%s+([%w_]+)%s*=%s*(.-)%s*;?$")
 if not fName then
 fName = trimmed:match("^[%w_%*%s]+%s+([%w_]+)%s*;?$")
 fVal = "nil"
 else
 fVal = transformStatement(fVal)
 end
 if fName then
 table.insert(structFields, { name = fName, val = fVal })
 end
  

 -- 7. Function declaration: [static] <returnType> func_name(args) {

 elseif not trimmed:find("=") and trimmed:match("^[%w_%*%s]+%s+([%w_]+)%s*%((.-)%)%s*{") then
 local modifiers, funcName, rawArgs = trimmed:match("^(.-)%s*([%w_]+)%s*%((.-)%)%s*{")
 local isStatic = modifiers and modifiers:find("%f[%w_]static%f[^%w_]") ~= nil
 local argsStr = parseArgs(rawArgs)
 table.insert(blockStack, "func")
  
 if isStatic or isHeader then
 table.insert(out, string.format("local function %s(%s)", funcName, argsStr))
 else
 table.insert(out, string.format("function %s(%s)", funcName, argsStr))
 end
  
 if funcName == "main" then
 exports.hasMain = true
 end
  

 -- 8. For loop: for (int i = 0; i < n; i++) {

 elseif trimmed:match("^for%s*%(") then
 local var, startVal, op, endVal = trimmed:match("^for%s*%(%s*[%w_]*%s*([%w_]+)%s*=%s*(.-)%s*;%s*[%w_]+%s*([<>]=?)%s*(.-)%s*;.-%)%s*{")
 if var then
 local limit = (op == "<") and ("(" .. endVal .. ") - 1") or endVal
 table.insert(out, string.format("for %s = %s, %s do", var, startVal, limit))
 table.insert(blockStack, "control")
 else
 printError(string.format("Syntax Error (line %d): Malformed 'for' loop", lineNum))
 hasCompileError = true
 return nil
 end
  

 -- 9. Conditionals: if / else if / else

 elseif trimmed:match("^}%s*else%s+if%s*%(") then
 local cond = trimmed:match("^}%s*else%s+if%s*%((.-)%)%s*{")
 table.insert(out, "elseif " .. transformStatement(cond) .. " then")

 elseif trimmed:match("^}%s*else%s*{") then
 table.insert(out, "else")

 elseif trimmed:match("^if%s*%(") then
 local cond = trimmed:match("^if%s*%((.-)%)%s*{")
 table.insert(out, "if " .. transformStatement(cond) .. " then")
 table.insert(blockStack, "control")
  

 -- 10. While loop: while (...) {

 elseif trimmed:match("^while%s*%(") then
 local cond = trimmed:match("^while%s*%((.-)%)%s*{")
 table.insert(out, "while " .. transformStatement(cond) .. " do")
 table.insert(blockStack, "control")
  

 -- 11. Table / struct initializer opening: struct Player p = { or var arr = {

 elseif trimmed:match("{%s*$") and (trimmed:find("=") or trimmed:find("%(")) then
 table.insert(out, transformStatement(trimmed))
 table.insert(blockStack, "table")
  

 -- 12. Closing brace }

 elseif trimmed == "}" or trimmed == "};" or trimmed == "});" then
 local closedBlock = table.remove(blockStack)
 if closedBlock == "table" then
 table.insert(out, (trimmed:gsub(";", "")))
 elseif closedBlock == "struct" then
 -- Generate constructor helper new_<StructName>()
 table.insert(out, string.format("local function new_%s(init)", currentStruct))
 table.insert(out, " local obj = init or {}")
 for _, f in ipairs(structFields) do
 table.insert(out, string.format(" if obj.%s == nil then obj.%s = %s end", f.name, f.name, f.val))
 end
 table.insert(out, " return obj")
 table.insert(out, "end")
 currentStruct = nil
 structFields = {}
 else
 table.insert(out, "end")
 end
  

 -- 13. Standard statements

 elseif trimmed ~= "" then
 table.insert(out, transformStatement(trimmed))

 end
 end
  
 local body = table.concat(out, "\n")
 if not isHeader and exports.hasMain then

 body = body .. "\n\nif main then local _args = {...}; os.exit(main(#_args, _args) or 0) end"
 end
 return body
  end
  
  -- Run compilation
  local mainSource = readFile(inputPath)
  if not mainSource then
 printError("Error: Unable to read source file -> " .. inputPath)
 return
  end
  
  local compiledBody = transpile(mainSource, false, fs.getDir(inputPath))
  if hasCompileError or not compiledBody then
 return
  end
  
  -- Generate final output bundle
  local bundle = {
 "-- Compiled by LightC (light) for lightOS",
 "local __EMBEDDED_ASSETS = {"
  }
  
  for name, asset in pairs(embeddedAssets) do
 table.insert(bundle, string.format(" [%q] = %q,", name, asset.data))
  end
  
  table.insert(bundle, "}")
  table.insert(bundle, [[
  local function __requireAsset(name)
 local data = __EMBEDDED_ASSETS[name]
 if data == nil then

 printError("Runtime Error: Embedded asset '" .. tostring(name) .. "' not found!")
 end
 return data
  end
  ]])
  
  table.insert(bundle, compiledBody)
  
  local outFile = fs.open(outputPath, "w")
  if not outFile then
 printError("Error: Failed to write output file -> " .. outputPath)
 return
  end
  outFile.write(table.concat(bundle, "\n"))
  outFile.close()
  
  print("Compiled successfully: " .. outputPath)
 bin/lsc:
  local args = {...}
  if #args < 1 then
 print("Usage: lsc <input.ll> [output.lua]")
 return
  end
  
  local curDir = shell and shell.dir() or ""
  local function resolvePath(p)
 if p:sub(1, 1) == "/" then return p end
 return fs.combine(curDir, p)
  end
  
  local inputPath = resolvePath(args[1])
  local outputPath = args[2] and resolvePath(args[2]) or (inputPath:gsub("%.[^%.]+$", "") .. ".lua")
  
  if not fs.exists(inputPath) then
 printError("Error: File not found -> " .. inputPath)
 return
  end
  
  local function readFile(path)
 local f = fs.open(path, "r")
 if not f then return nil end
 local content = f.readAll()
 f.close()
 return content
  end
  
  local embeddedAssets = {}
  local hasCompileError = false
  local SYSTEM_LIB_DIR = "/.var/light/lib"
  
  -- Helper to clean typed arguments: "(string name, int age)" -> "name, age"
  local function parseArgs(rawArgs)
 local cleanArgs = {}
 for arg in rawArgs:gmatch("[^,]+") do

 local argName = arg:match("([%w_]+)%s*$")

 if argName then table.insert(cleanArgs, argName) end
 end
 return table.concat(cleanArgs, ", ")
  end
  
  -- Helper to transform expressions & statements
  local function transformStatement(stmt, inClass, baseClass)
 stmt = stmt:gsub(";%s*$", "")
 stmt = stmt:gsub("//.*$", "")
  
 -- Console shortcuts
 stmt = stmt:gsub("Console%.WriteLine", "print")
 stmt = stmt:gsub("Console%.Write", "write")
  
 -- Replace 'this.' and 'this' inside class methods/constructors
 if inClass then

 stmt = stmt:gsub("%f[%w_]this%.", "self.")

 stmt = stmt:gsub("%f[%w_]this%f[^%w_]", "self")
  

 -- Handle base.Method(args) -> BaseClass.Method(self, args)

 if baseClass then
 stmt = stmt:gsub("%f[%w_]base%.([%w_]+)%s*%(%s*%)", baseClass .. ".%1(self)")
 stmt = stmt:gsub("%f[%w_]base%.([%w_]+)%s*%(", baseClass .. ".%1(self, ")

 end
 end
  
 -- Transform 'new ClassName(args)' or 'new mod.ClassName(args)' -> 'ClassName.new(args)'
 stmt = stmt:gsub("new%s+([%w_%.]+)%s*%(", "%1.new(")
  
 -- String concatenation (+) -> (..) when quotes are present
 if stmt:find('"') or stmt:find("'") then

 stmt = stmt:gsub("%s*%+%s*", " .. ")
 end
  
 -- Typed local variables: string x = "a" -> local x = "a"
 local dtype, rest = stmt:match("^([%w_%.]+)%s+([%w_]+%s*=.*)$")
 if dtype and dtype ~= "return" and dtype ~= "else" and not dtype:find("%.") then

 stmt = "local " .. rest
 elseif dtype and dtype:find("%.") and rest then

 stmt = "local " .. rest
 end
  
 -- null -> nil
 stmt = stmt:gsub("%f[%w_]null%f[^%w_]", "nil")
  
 return stmt
  end
  
  -- Forward declaration for mutual recursion between embedAsset and transpile
  local transpile
  
  local function embedAsset(assetPath, lineNum)
 local assetKey = fs.getName(assetPath)
 if embeddedAssets[assetKey] ~= nil then

 return true
 end
  
 local rawContent = readFile(assetPath)
 if not rawContent then

 printError(string.format("Build Error (line %d): Failed to read asset '%s'", lineNum, assetPath))

 hasCompileError = true

 return false
 end
  
 if assetPath:match("%.ll$") or assetPath:match("%.cs$") then

 local compiledModule = transpile(rawContent, true, fs.getDir(assetPath))

 if hasCompileError then return false end

 embeddedAssets[assetKey] = {
 type = "code",
 data = compiledModule

 }
 else

 embeddedAssets[assetKey] = {
 type = "raw",
 data = rawContent

 }
 end
 return true
  end
  
  -- Transpile C#-like syntax to Lua
  transpile = function(source, isModule, baseDir)
 local lines = {}
 for line in (source .. "\n"):gmatch("(.-)\r?\n") do

 table.insert(lines, line)
 end
  
 local out = {}
 local exports = {}
 local blockStack = {} -- tracks "namespace", "class", "func", "control"
 local currentClass = nil
 local currentBaseClass = nil
 local classFields = {}
  
 for lineNum, line in ipairs(lines) do

 if hasCompileError then return nil end

 local trimmed = line:match("^%s*(.-)%s*$")
  

 -- 1. Handle $onBuild "file.ext";

 local buildFile = trimmed:match('^%$onBuild%s+"([^"]+)"%s*;?$')

 if buildFile then
 local fullAssetPath = buildFile:sub(1, 1) == "/" and buildFile or fs.combine(baseDir, buildFile)
 if not embedAsset(fullAssetPath, lineNum) then
 return nil
 end
  

 -- 2. Handle using "file.ext" as alias; or using "file.ext";

 -- If not already embedded via $onBuild, searches in /.var/light/lib/

 elseif trimmed:match('^using%s+"') then
 local target, alias = trimmed:match('^using%s+"([^"]+)"%s+as%s+([%w_]+)%s*;?$')
 if not target then
 target = trimmed:match('^using%s+"([^"]+)"%s*;?$')
 alias = target and fs.getName(target):gsub("%.[^%.]+$", "")
 end
 if target and alias then
 local assetKey = fs.getName(target)
 if not embeddedAssets[assetKey] then
 local sysCandidates = {
 fs.combine(SYSTEM_LIB_DIR, target),
 fs.combine(SYSTEM_LIB_DIR, target .. ".ll"),
 fs.combine(SYSTEM_LIB_DIR, target .. ".lua")
 }
 local foundSysPath = nil
 for _, candidate in ipairs(sysCandidates) do
 if fs.exists(candidate) and not fs.isDir(candidate) then
 foundSysPath = candidate
 break
 end
 end
  
 if foundSysPath then
 assetKey = fs.getName(foundSysPath)
 if not embedAsset(foundSysPath, lineNum) then
 return nil
 end
 else
 printError(string.format("Build Error (line %d): Asset '%s' was not embedded with $onBuild and was not found in %s", lineNum, target, SYSTEM_LIB_DIR))
 hasCompileError = true
 return nil
 end
 end
 table.insert(out, string.format('local %s = __requireAsset("%s")', alias, assetKey))
 else
 printError(string.format("Syntax Error (line %d): Invalid 'using' directive", lineNum))
 hasCompileError = true
 return nil
 end
  

 -- 3. Single-line comments // -> --

 elseif trimmed:match("^//") then
 table.insert(out, (line:gsub("//", "--", 1)))
  

 -- 4. Namespace wrapper

 elseif trimmed:match("^namespace%s+[%w_%.]+%s*{") then
 table.insert(blockStack, "namespace")
  

 -- 5. Class declaration with optional inheritance:

 -- [public/private] class ClassName [: BaseClass] {

 elseif trimmed:match("^[public%s|private%s|internal%s|static%s]*class%s+([%w_]+)") and trimmed:match("{%s*$") then
 local className, baseName = trimmed:match("class%s+([%w_]+)%s*:%s*([%w_%.]+)%s*{")
 if not className then
 className = trimmed:match("class%s+([%w_]+)%s*{")
 end
  
 if not className then
 printError(string.format("Syntax Error (line %d): Malformed class declaration", lineNum))
 hasCompileError = true
 return nil
 end
  
 currentClass = className
 currentBaseClass = baseName
 classFields = {}
 table.insert(blockStack, "class")
  
 if isModule then
 table.insert(out, string.format("_M.%s = {}", className))
 table.insert(out, string.format("local %s = _M.%s", className, className))
 else
 table.insert(out, string.format("local %s = {}", className))
 end
  
 if baseName then
 table.insert(out, string.format("setmetatable(%s, { __index = %s })", className, baseName))
 end
 table.insert(out, string.format("%s.__index = %s", className, className))
  

 -- 6. Class Constructor with optional ': base(args)' initializer:

 -- [public/private] ClassName(args) [: base(baseArgs)] {

 elseif currentClass and trimmed:match("^[public%s|private%s]*" .. currentClass .. "%s*%(") and trimmed:match("{%s*$") then
 local rawArgs, baseArgs = trimmed:match(currentClass .. "%s*%((.-)%)%s*:%s*base%s*%((.-)%)%s*{")
 if not rawArgs then
 rawArgs = trimmed:match(currentClass .. "%s*%((.-)%)%s*{")
 end
  
 local argsStr = parseArgs(rawArgs or "")
 table.insert(blockStack, "func")
  
 table.insert(out, string.format("function %s.new(%s)", currentClass, argsStr))
  
 if currentBaseClass then
 local cleanBaseArgs = baseArgs and transformStatement(baseArgs, false, nil) or ""
 table.insert(out, string.format(" local self = %s.new(%s)", currentBaseClass, cleanBaseArgs))
 table.insert(out, string.format(" setmetatable(self, %s)", currentClass))
 else
 table.insert(out, string.format(" local self = setmetatable({}, %s)", currentClass))
 end
  
 for _, field in ipairs(classFields) do
 table.insert(out, string.format(" self.%s = %s", field.name, field.val))
 end
 exports.hasConstructor = true
  

 -- 7. Class Field declaration

 elseif currentClass and blockStack[#blockStack] == "class" and trimmed:match("^[public%s|private%s|protected%s]*[%w_%[%]<>]+%s+([%w_]+)") and not trimmed:find("%(") then
 local fieldName, defaultVal = trimmed:match("^[public%s|private%s|protected%s]*[%w_%[%]<>]+%s+([%w_]+)%s*=%s*(.-)%s*;?$")
 if not fieldName then
 fieldName = trimmed:match("^[public%s|private%s|protected%s]*[%w_%[%]<>]+%s+([%w_]+)%s*;?$")
 defaultVal = "nil"
 else
 defaultVal = transformStatement(defaultVal, false, nil)
 end
 if fieldName then
 table.insert(classFields, { name = fieldName, val = defaultVal })
 end
  

 -- 8. Method or Function declaration (supports virtual / override modifiers)

 elseif trimmed:match("^[public%s|private%s|protected%s|static%s|virtual%s|override%s]*[%w_%[%]<>]+%s+([%w_]+)%s*%((.-)%)%s*{") then
 local modifiers, funcName, rawArgs = trimmed:match("^(.-)%s*[%w_%[%]<>]+%s+([%w_]+)%s*%((.-)%)%s*{")
 local isStatic = modifiers and modifiers:find("static") ~= nil
 local argsStr = parseArgs(rawArgs)
 table.insert(blockStack, "func")
  
 if currentClass then
 if isStatic then
 table.insert(out, string.format("function %s.%s(%s)", currentClass, funcName, argsStr))
 else
 table.insert(out, string.format("function %s:%s(%s)", currentClass, funcName, argsStr))
 end
 if funcName == "Main" then
 exports.mainClass = currentClass
 end
 elseif isModule then
 table.insert(out, string.format("function _M.%s(%s)", funcName, argsStr))
 else
 table.insert(out, string.format("local function %s(%s)", funcName, argsStr))
 if funcName == "Main" then
 exports.hasMain = true
 end
 end
  

 -- 9. For loops

 elseif trimmed:match("^for%s*%(") then
 local var, startVal, op, endVal = trimmed:match("^for%s*%(%s*[%w_]*%s*([%w_]+)%s*=%s*(.-)%s*;%s*[%w_]+%s*([<>]=?)%s*(.-)%s*;.-%)%s*{")
 if var then
 local limit = (op == "<") and ("(" .. endVal .. ") - 1") or endVal
 table.insert(out, string.format("for %s = %s, %s do", var, startVal, limit))
 table.insert(blockStack, "control")
 else
 printError(string.format("Syntax Error (line %d): Malformed 'for' loop", lineNum))
 hasCompileError = true
 return nil
 end
  

 -- 10. Conditionals: if / else if / else

 elseif trimmed:match("^}%s*else%s+if%s*%(") then
 local cond = trimmed:match("^}%s*else%s+if%s*%((.-)%)%s*{")
 cond = transformStatement(cond, currentClass ~= nil, currentBaseClass):gsub("!=", "~="):gsub("&&", " and "):gsub("||", " or ")
 table.insert(out, "elseif " .. cond .. " then")

 elseif trimmed:match("^}%s*else%s*{") then
 table.insert(out, "else")

 elseif trimmed:match("^if%s*%(") then
 local cond = trimmed:match("^if%s*%((.-)%)%s*{")
 cond = transformStatement(cond, currentClass ~= nil, currentBaseClass):gsub("!=", "~="):gsub("&&", " and "):gsub("||", " or ")
 table.insert(out, "if " .. cond .. " then")
 table.insert(blockStack, "control")
  

 -- 11. While loops

 elseif trimmed:match("^while%s*%(") then
 local cond = trimmed:match("^while%s*%((.-)%)%s*{")
 cond = transformStatement(cond, currentClass ~= nil, currentBaseClass):gsub("!=", "~="):gsub("&&", " and "):gsub("||", " or ")
 table.insert(out, "while " .. cond .. " do")
 table.insert(blockStack, "control")
  

 -- 12. Closing brace }

 elseif trimmed == "}" then
 local closedBlock = table.remove(blockStack)
 if closedBlock == "namespace" then
 -- Namespace has no 'end' in Lua
 elseif closedBlock == "class" then
 if not exports.hasConstructor then
 table.insert(out, string.format("function %s.new(...)", currentClass))
 if currentBaseClass then
 table.insert(out, string.format(" local self = %s.new(...)", currentBaseClass))
 table.insert(out, string.format(" setmetatable(self, %s)", currentClass))
 else
 table.insert(out, string.format(" local self = setmetatable({}, %s)", currentClass))
 end
 for _, field in ipairs(classFields) do
 table.insert(out, string.format(" self.%s = %s", field.name, field.val))
 end
 table.insert(out, " return self")
 table.insert(out, "end")
 end
 currentClass = nil
 currentBaseClass = nil
 classFields = {}
 exports.hasConstructor = false
 elseif closedBlock == "func" then
 if currentClass and blockStack[#blockStack] == "class" then
 for i = #out, 1, -1 do
 if out[i]:match("^function " .. currentClass .. "%.new%(") then
 table.insert(out, " return self")
 break
 elseif out[i]:match("^function ") then
 break
 end
 end
 end
 table.insert(out, "end")
 else
 table.insert(out, "end")
 end
  

 -- 13. Standard statements

 elseif trimmed ~= "" then
 local stmt = transformStatement(trimmed, currentClass ~= nil, currentBaseClass)
 table.insert(out, stmt)

 end
 end
  
 local body = table.concat(out, "\n")
 if isModule then

 return "local _M = {}\n" .. body .. "\nreturn _M"
 else

 if exports.mainClass then
 body = body .. string.format("\n\nif %s and %s.Main then %s.Main({...}) end", exports.mainClass, exports.mainClass, exports.mainClass)

 elseif exports.hasMain then
 body = body .. "\n\nif Main then Main({...}) end"

 end

 return body
 end
  end
  
  -- Run compilation
  local mainSource = readFile(inputPath)
  if not mainSource then
 printError("Error: Unable to read source file -> " .. inputPath)
 return
  end
  
  local compiledBody = transpile(mainSource, false, fs.getDir(inputPath))
  if hasCompileError or not compiledBody then
 return
  end
  
  -- Generate final output bundle (without #!/bin/lua header)
  local bundle = {
 "-- Compiled by lightSharp (lsc) for lightOS",
 "local __EMBEDDED_ASSETS = {"
  }
  
  for name, asset in pairs(embeddedAssets) do
 if asset.type == "code" then

 table.insert(bundle, string.format(" [%q] = { type = 'code', loader = function(__requireAsset)\n%s\n end },", name, asset.data))
 else

 table.insert(bundle, string.format(" [%q] = { type = 'raw', data = %q },", name, asset.data))
 end
  end
  
  table.insert(bundle, "}")
  table.insert(bundle, [[
  local __LOADED_ASSETS = {}
  local function __requireAsset(name)
 if __LOADED_ASSETS[name] ~= nil then return __LOADED_ASSETS[name] end
 local asset = __EMBEDDED_ASSETS[name]
 if not asset then

 printError("Runtime Error: Embedded asset '" .. tostring(name) .. "' not found!")

 return nil
 end
 if asset.type == "code" then

 local res = asset.loader(__requireAsset)

 __LOADED_ASSETS[name] = res

 return res
 else

 __LOADED_ASSETS[name] = asset.data

 return asset.data
 end
  end
  ]])
  
  table.insert(bundle, compiledBody)
  
  local outFile = fs.open(outputPath, "w")
  if not outFile then
 printError("Error: Failed to write output file -> " .. outputPath)
 return
  end
  outFile.write(table.concat(bundle, "\n"))
  outFile.close()
  
  print("Compiled successfully: " .. outputPath)
 lib/gelaxy/button.lua:
  -- Copyright (C) 2026 redbuttontheare@gmail.com
  --
  -- This program is free software: you can redistribute it and/or modify
  -- it under the terms of the GNU General Public License as published by
  -- the Free Software Foundation, either version 3 of the License, or
  -- (at your option) any later version.
  --
  -- This program is distributed in the hope that it will be useful,
  -- but WITHOUT ANY WARRANTY; without even the implied warranty of
  -- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
  -- GNU General Public License for more details.
  
  local button = {}
  button.__index = button
  
  -- button.new(x, y, width, text, bgColor, textColor, on_click_function)
  function button.new(x, y, width, text, bgColor, textColor, on_click_function)
 local self = setmetatable({}, button)
 self.x = x
 self.y = y
 self.width = width
 self.text = text
 self.bgColor = bgColor
 self.textColor = textColor
 self.onClick = on_click_function or function() end
 return self
  end
  
  function button:draw()
 local label = " " .. self.text .. " "
 local padding = math.floor((self.width - #label) / 2)
 local line = string.rep(" ", padding) .. label ..
 string.rep(" ", self.width - padding - #label)
  
 term.setCursorPos(self.x, self.y)
 term.setBackgroundColor(self.bgColor)
 term.setTextColor(self.textColor)
 term.write(line)
 term.setBackgroundColor(colors.black)
  end
  
  function button:isClicked(cx, cy)
 return cx >= self.x and cx < self.x + self.width and cy == self.y
  end
  
  function button:handleClick(cx, cy)
 if self:isClicked(cx, cy) then

 self.onClick()

 return true
 end
 return false
  end
  
  return button
 lib/gelaxy/checkbox.lua:
  -- Copyright (C) 2026 redbuttontheare@gmail.com
  --
  -- This program is free software: you can redistribute it and/or modify
  -- it under the terms of the GNU General Public License as published by
  -- the Free Software Foundation, either version 3 of the License, or
  -- (at your option) any later version.
  --
  -- This program is distributed in the hope that it will be useful,
  -- but WITHOUT ANY WARRANTY; without even the implied warranty of
  -- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
  -- GNU General Public License for more details.
  
  local checkbox = {}
  checkbox.__index = checkbox
  
  function checkbox.new(x, y, label, checked, on_toggle_function)
 local self = setmetatable({}, checkbox)
 self.x = x
 self.y = y
 self.label = label
 self.checked = checked or false
 self.onToggle = on_toggle_function or function() end
 return self
  end
  
  function checkbox:draw()
 term.setCursorPos(self.x, self.y)
  
 local box = self.checked and "[x]" or "[ ]"
 term.write(box .. " " .. self.label)
  end
  
  function checkbox:width()
 return 4 + #self.label
  end
  
  function checkbox:isClicked(cx, cy)
 return cx >= self.x and cx < self.x + self:width() and cy == self.y
  end
  
  function checkbox:setChecked(state)
 self.checked = state
 self.onToggle(self.checked)
  end
  
  function checkbox:toggle()
 self:setChecked(not self.checked)
  end
  
  function checkbox:handleClick(cx, cy)
 if self:isClicked(cx, cy) then

 self:toggle()

 return true
 end
 return false
  end
  
  return checkbox
  
 lib/gelaxy/dialog.lua:
  -- Copyright (C) 2026 redbuttontheare@gmail.com
  --
  -- This program is free software: you can redistribute it and/or modify
  -- it under the terms of the GNU General Public License as published by
  -- the Free Software Foundation, either version 3 of the License, or
  -- (at your option) any later version.
  --
  -- This program is distributed in the hope that it will be useful,
  -- but WITHOUT ANY WARRANTY; without even the implied warranty of
  -- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
  -- GNU General Public License for more details.
  
  local dialog = {}
  dialog.__index = dialog
  
  local function wrapText(text, maxWidth)
 local lines = {}
  
 for paragraph in (tostring(text) .. "\n"):gmatch("(.-)\n") do

 local before = #lines

 local current = ""
  

 for word in paragraph:gmatch("%S+") do
 local rest = word
 while #rest > maxWidth do
 if current ~= "" then
 table.insert(lines, current)
 current = ""
 end
 table.insert(lines, rest:sub(1, maxWidth))
 rest = rest:sub(maxWidth + 1)
 end
  
 if current == "" then
 current = rest
 elseif #current + 1 + #rest <= maxWidth then
 current = current .. " " .. rest
 else
 table.insert(lines, current)
 current = rest
 end

 end
  

 if current ~= "" then
 table.insert(lines, current)

 end
  

 if #lines == before then
 table.insert(lines, "")

 end
 end
  
 return lines
  end
  
  function dialog.new(title, message, labels)
 local self = setmetatable({}, dialog)
 self.title = tostring(title or "")
 self.message = tostring(message or "")
 self.labels = (labels and #labels > 0) and labels or { "OK" }
 self.defaultIndex = 1
 self.bgColor = colors.lightGray
 self.textColor = colors.black
 self.titleColor = colors.blue
 self.titleTextColor = colors.white
 self.buttonColor = colors.gray
 self.buttonTextColor = colors.white
 self.focusColor = colors.blue
 return self
  end
  
  function dialog:layout()
 local termW, termH = term.getSize()
  
 local buttonsWidth = 0
 for i, label in ipairs(self.labels) do

 buttonsWidth = buttonsWidth + #label + 2

 if i > 1 then
 buttonsWidth = buttonsWidth + 2

 end
 end
  
 local maxInner = math.max(termW - 6, 1)
 local lines = wrapText(self.message, maxInner)
  
 local maxLines = math.max(termH - 6, 1)
 if #lines > maxLines then

 local trimmed = {}

 for i = 1, maxLines do
 trimmed[i] = lines[i]

 end

 trimmed[maxLines] = "..."

 lines = trimmed
 end
  
 local longest = math.max(#self.title + 2, buttonsWidth, 12)
 for _, line in ipairs(lines) do

 longest = math.max(longest, #line)
 end
  
 local inner = math.min(longest, maxInner)
 local w = inner + 4
 local h = #lines + 5
  
 local x = math.max(math.floor((termW - w) / 2) + 1, 1)
 local y = math.max(math.floor((termH - h) / 2) + 1, 1)
  
 local buttonRow = y + 3 + #lines
 local buttons = {}
 local bx = x + math.floor((w - buttonsWidth) / 2)
 for i, label in ipairs(self.labels) do

 local bw = #label + 2

 buttons[i] = { x1 = bx, x2 = bx + bw - 1, label = label }

 bx = bx + bw + 2
 end
  
 return {

 termW = termW, termH = termH,

 x = x, y = y, w = w, h = h,

 lines = lines, buttons = buttons, buttonRow = buttonRow,
 }
  end
  
  function dialog:draw(L, focus)
 term.setBackgroundColor(colors.gray)
 if L.x + L.w <= L.termW then

 for row = L.y + 1, math.min(L.y + L.h, L.termH) do
 term.setCursorPos(L.x + L.w, row)
 term.write(" ")

 end
 end
 if L.y + L.h <= L.termH then

 term.setCursorPos(L.x + 1, L.y + L.h)

 term.write(string.rep(" ", math.min(L.w, L.termW - L.x)))
 end
  
 for row = 0, L.h - 1 do

 term.setCursorPos(L.x, L.y + row)

 term.setBackgroundColor(row == 0 and self.titleColor or self.bgColor)

 term.write(string.rep(" ", L.w))
 end
  
 term.setCursorPos(L.x + 1, L.y)
 term.setBackgroundColor(self.titleColor)
 term.setTextColor(self.titleTextColor)
 term.write(self.title:sub(1, L.w - 2))
  
 term.setBackgroundColor(self.bgColor)
 term.setTextColor(self.textColor)
 for i, line in ipairs(L.lines) do

 term.setCursorPos(L.x + 2, L.y + 1 + i)

 term.write(line)
 end
  
 term.setTextColor(self.buttonTextColor)
 for i, b in ipairs(L.buttons) do

 term.setCursorPos(b.x1, L.buttonRow)

 term.setBackgroundColor(i == focus and self.focusColor or self.buttonColor)

 term.write(" " .. b.label .. " ")
 end
  
 term.setBackgroundColor(colors.black)
 term.setTextColor(colors.white)
  end
  
  function dialog:show()
 local L = self:layout()
 local count = #self.labels
 local focus = math.max(1, math.min(self.defaultIndex, count))
  
 self:draw(L, focus)
  
 while true do

 local ev = { os.pullEvent() }

 local name = ev[1]
  

 if name == "mouse_click" then
 local cx, cy = ev[3], ev[4]
 if cy == L.buttonRow then
 for i, b in ipairs(L.buttons) do
 if cx >= b.x1 and cx <= b.x2 then
 return i, b.label
 end
 end
 end
  

 elseif name == "key" then
 local key = ev[2]
 if key == keys.enter then
 return focus, self.labels[focus]
 elseif key == keys.left then
 focus = (focus - 2) % count + 1
 self:draw(L, focus)
 elseif key == keys.right or key == keys.tab then
 focus = focus % count + 1
 self:draw(L, focus)
 end

 end
 end
  end
  
  function dialog.alert(title, message)
 dialog.new(title, message, { "OK" }):show()
 return true
  end
  
  function dialog.confirm(title, message, defaultYes)
 local d = dialog.new(title, message, { "Yes", "No" })
 d.defaultIndex = defaultYes and 1 or 2
 local index = d:show()
 return index == 1
  end
  
  return dialog
 lib/gelaxy/listbox.lua:
  -- Copyright (C) 2026 redbuttontheare@gmail.com
  --
  -- This program is free software: you can redistribute it and/or modify
  -- it under the terms of the GNU General Public License as published by
  -- the Free Software Foundation, either version 3 of the License, or
  -- (at your option) any later version.
  --
  -- This program is distributed in the hope that it will be useful,
  -- but WITHOUT ANY WARRANTY; without even the implied warranty of
  -- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
  -- GNU General Public License for more details.
  
  local listbox = {}
  listbox.__index = listbox
  
  function listbox.new(x, y, width, height, items, on_select_function)
 local self = setmetatable({}, listbox)
 self.x = x
 self.y = y
 self.width = width
 self.height = height
 self.items = items or {}
 self.selectedIndex = nil
 self.scrollOffset = 0
 self.onSelect = on_select_function or function() end
 return self
  end
  
  function listbox:setItems(items)
 self.items = items or {}
 self.selectedIndex = nil
 self.scrollOffset = 0
  end
  
  function listbox:getSelected()
 if not self.selectedIndex then return nil, nil end
 return self.items[self.selectedIndex], self.selectedIndex
  end
  
  function listbox:draw()
 for row = 0, self.height - 1 do

 local itemIndex = self.scrollOffset + row + 1

 local item = self.items[itemIndex]
  

 term.setCursorPos(self.x, self.y + row)
  

 if item then
 local isSelected = (itemIndex == self.selectedIndex)
  
 if isSelected then
 term.setBackgroundColor(colors.white)
 term.setTextColor(colors.black)
 else
 term.setBackgroundColor(colors.black)
 term.setTextColor(colors.white)
 end
  
 local text = item
 if #text > self.width then
 text = text:sub(1, self.width)
 end
 local padded = text .. string.rep(" ", self.width - #text)
 term.write(padded)

 else
 term.setBackgroundColor(colors.black)
 term.setTextColor(colors.white)
 term.write(string.rep(" ", self.width))

 end
 end
  
 term.setBackgroundColor(colors.black)
 term.setTextColor(colors.white)
  end
  
  function listbox:isClicked(cx, cy)
 return cx >= self.x and cx < self.x + self.width

 and cy >= self.y and cy < self.y + self.height
  end
  
  function listbox:handleClick(cx, cy)
 if not self:isClicked(cx, cy) then

 return false
 end
  
 local row = cy - self.y
 local itemIndex = self.scrollOffset + row + 1
 local item = self.items[itemIndex]
  
 if item then

 self.selectedIndex = itemIndex

 self.onSelect(item, itemIndex)
 end
  
 return true
  end
  
  function listbox:handleScroll(direction, cx, cy)
 if not self:isClicked(cx, cy) then

 return false
 end
  
 local maxOffset = math.max(0, #self.items - self.height)
 self.scrollOffset = self.scrollOffset + direction
 self.scrollOffset = math.max(0, math.min(self.scrollOffset, maxOffset))
  
 return true
  end
  
  return listbox
 lib/gelaxy/menubar.lua:
  local menubar = {}
  
  local barColor = colors.white
  local barTextColor = colors.black
  local dropColor = colors.lightGray
  local dropTextColor = colors.black
  local activeColor = colors.blue
  local activeTextColor = colors.white
  
  local menus = {}
  local openMenu = nil
  local barY = 1
  
  function menubar.create(color, text_color, y)
 barColor = color or colors.white
 barTextColor = text_color or colors.black
 barY = y or 1
 menus = {}
 openMenu = nil
  end
  
  function menubar.setDropColors(bg, fg, activeBg, activeFg)
 dropColor = bg or dropColor
 dropTextColor = fg or dropTextColor
 activeColor = activeBg or activeColor
 activeTextColor = activeFg or activeTextColor
  end
  
  function menubar.addmenu(menuname, tbl)
 local menuObj = tbl or {}
 menuObj.name = menuname
 menuObj.items = menuObj.items or {}
 menuObj.x1 = 0
 menuObj.x2 = 0
 table.insert(menus, menuObj)
 return menuObj
  end
  
  function menubar.addcommand(commandname, parent_menu, func)
 if type(parent_menu) ~= "table" then return end
 parent_menu.items = parent_menu.items or {}
 table.insert(parent_menu.items, {

 type = "command",

 name = commandname,

 callback = func
 })
  end
  
  function menubar.addseparator(parent_menu)
 if type(parent_menu) ~= "table" then return end
 parent_menu.items = parent_menu.items or {}
 table.insert(parent_menu.items, {

 type = "separator"
 })
  end
  
  function menubar.draw()
 local w, h = term.getSize()
 term.setCursorPos(1, barY)
 term.setBackgroundColor(barColor)
 term.setTextColor(barTextColor)
 term.clearLine()
  
 local x = 1
 for _, menu in ipairs(menus) do

 local label = " " .. menu.name .. " "

 local isOpen = (openMenu == menu)
  

 term.setBackgroundColor(isOpen and activeColor or barColor)

 term.setTextColor(isOpen and activeTextColor or barTextColor)

 term.setCursorPos(x, barY)

 term.write(label)
  

 menu.x1 = x

 menu.x2 = x + #label - 1

 x = x + #label
 end
  
 if openMenu and #openMenu.items > 0 then

 local maxW = 0

 for _, item in ipairs(openMenu.items) do
 if item.type == "command" and #item.name > maxW then
 maxW = #item.name
 end

 end

 maxW = math.max(maxW + 2, 6)
  

 local dropX = openMenu.x1

 if dropX + maxW - 1 > w then
 dropX = math.max(1, w - maxW + 1)

 end
  

 openMenu.dropBox = {
 x1 = dropX,
 x2 = dropX + maxW - 1,
 y1 = barY + 1,
 y2 = barY + #openMenu.items

 }
  

 for i, item in ipairs(openMenu.items) do
 local y = barY + i
 if y > h then break end
  
 term.setCursorPos(dropX, y)
 term.setBackgroundColor(dropColor)
 term.setTextColor(dropTextColor)
  
 if item.type == "separator" then
 term.write(("-" ):rep(maxW))
 else
 local text = " " .. item.name
 term.write(text .. (" "):rep(maxW - #text))
 end

 end
 end
  
 term.setBackgroundColor(colors.black)
 term.setTextColor(colors.white)
  end
  
  function menubar.handleEvent(event, p1, p2, p3)
 if event ~= "mouse_click" then return false end
 local btn, mx, my = p1, p2, p3
  
 if my == barY then

 for _, menu in ipairs(menus) do
 if mx >= menu.x1 and mx <= menu.x2 then
 if openMenu == menu then
 openMenu = nil
 else
 openMenu = menu
 end
 return true
 end

 end

 if openMenu then
 openMenu = nil
 return true

 end

 return false
 end
  
 if openMenu and openMenu.dropBox then

 local b = openMenu.dropBox

 if mx >= b.x1 and mx <= b.x2 and my >= b.y1 and my <= b.y2 then
 local idx = my - b.y1 + 1
 local item = openMenu.items[idx]
 if item and item.type == "command" then
 openMenu = nil
 if type(item.callback) == "function" then
 item.callback()
 end
 end
 return true

 else
 openMenu = nil
 return true

 end
 end
  
 return false
  end
  
  function menubar.isOpen()
 return openMenu ~= nil
  end
  
  return menubar
  
 lib/gelaxy/progressbar.lua:
  -- Copyright (C) 2026 redbuttontheare@gmail.com
  --
  -- This program is free software: you can redistribute it and/or modify
  -- it under the terms of the GNU General Public License as published by
  -- the Free Software Foundation, either version 3 of the License, or
  -- (at your option) any later version.
  --
  -- This program is distributed in the hope that it will be useful,
  -- but WITHOUT ANY WARRANTY; without even the implied warranty of
  -- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
  -- GNU General Public License for more details.
  
  local progressbar = {}
  progressbar.__index = progressbar
  
  function progressbar.new(x, y, width, max, fillColor, emptyColor)
 local self = setmetatable({}, progressbar)
 self.x = x
 self.y = y
 self.width = width
 self.max = (max and max > 0) and max or 100
 self.value = 0
 self.fillColor = fillColor or colors.green
 self.emptyColor = emptyColor or colors.gray
 self.textColor = colors.white
 self.showPercent = true
 return self
  end
  
  function progressbar:setValue(value)
 self.value = math.max(0, math.min(value, self.max))
  end
  
  function progressbar:increment(amount)
 self:setValue(self.value + (amount or 1))
  end
  
  function progressbar:setMax(max)
 if max and max > 0 then

 self.max = max

 self:setValue(self.value)
 end
  end
  
  function progressbar:getValue()
 return self.value
  end
  
  function progressbar:getPercent()
 return math.floor(self.value / self.max * 100 + 0.5)
  end
  
  function progressbar:draw()
 local filled = math.floor(self.width * self.value / self.max + 0.5)
  
 local label = ""
 if self.showPercent then

 label = self:getPercent() .. "%"

 if #label > self.width then
 label = ""

 end
 end
 local labelStart = math.floor((self.width - #label) / 2) + 1
  
 term.setCursorPos(self.x, self.y)
 term.setTextColor(self.textColor)
  
 for i = 1, self.width do

 if i <= filled then
 term.setBackgroundColor(self.fillColor)

 else
 term.setBackgroundColor(self.emptyColor)

 end
  

 local ch = " "

 if #label > 0 and i >= labelStart and i < labelStart + #label then
 ch = label:sub(i - labelStart + 1, i - labelStart + 1)

 end

 term.write(ch)
 end
  
 term.setBackgroundColor(colors.black)
 term.setTextColor(colors.white)
  end
  
  return progressbar
 lib/gelaxy/textbox.lua:
  -- Copyright (C) 2026 redbuttontheare@gmail.com
  --
  -- This program is free software: you can redistribute it and/or modify
  -- it under the terms of the GNU General Public License as published by
  -- the Free Software Foundation, either version 3 of the License, or
  -- (at your option) any later version.
  --
  -- This program is distributed in the hope that it will be useful,
  -- but WITHOUT ANY WARRANTY; without even the implied warranty of
  -- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
  -- GNU General Public License for more details.
  
  local textbox = {}
  textbox.__index = textbox
  
  function textbox.new(x, y, width, initialText, on_change_function)
 local self = setmetatable({}, textbox)
 self.x = x
 self.y = y
 self.width = width
 self.text = initialText or ""
 self.cursorPos = #self.text
 self.focused = false
 self.onChange = on_change_function or function() end
 return self
  end
  
  function textbox:draw()
 term.setCursorPos(self.x, self.y)
  
 local bg = self.focused and colors.gray or colors.black
 local fg = colors.white
  
 term.setBackgroundColor(bg)
 term.setTextColor(fg)
  
 local visibleText = self.text
 if #visibleText > self.width then

 visibleText = visibleText:sub(#visibleText - self.width + 1)
 end
  
 local padded = visibleText .. string.rep(" ", self.width - #visibleText)
 term.write(padded)
  
 term.setBackgroundColor(colors.black)
  
 if self.focused then

 local cursorX = self.x + math.min(self.cursorPos, self.width - 1)

 term.setCursorPos(cursorX, self.y)

 term.setCursorBlink(true)
 end
  end
  
  function textbox:isClicked(cx, cy)
 return cx >= self.x and cx < self.x + self.width and cy == self.y
  end
  
  function textbox:setFocused(state)
 self.focused = state
 if not state then

 term.setCursorBlink(false)
 end
  end
  
  function textbox:handleClick(cx, cy)
 if self:isClicked(cx, cy) then

 self:setFocused(true)

 self.cursorPos = #self.text

 return true
 end
 self:setFocused(false)
 return false
  end
  
  function textbox:handleChar(char)
 if not self.focused then return end
  
 local before = self.text:sub(1, self.cursorPos)
 local after = self.text:sub(self.cursorPos + 1)
 self.text = before .. char .. after
 self.cursorPos = self.cursorPos + 1
  
 self.onChange(self.text)
  end
  
  function textbox:handleKey(key)
 if not self.focused then return end
  
 if key == keys.backspace then

 if self.cursorPos > 0 then
 local before = self.text:sub(1, self.cursorPos - 1)
 local after = self.text:sub(self.cursorPos + 1)
 self.text = before .. after
 self.cursorPos = self.cursorPos - 1
 self.onChange(self.text)

 end
 elseif key == keys.left then

 self.cursorPos = math.max(0, self.cursorPos - 1)
 elseif key == keys.right then

 self.cursorPos = math.min(#self.text, self.cursorPos + 1)
 elseif key == keys.home then

 self.cursorPos = 0
 elseif key == keys["end"] then

 self.cursorPos = #self.text
 end
  end
  
  function textbox:getText()
 return self.text
  end
  
  function textbox:setText(text)
 self.text = text or ""
 self.cursorPos = #self.text
 self.onChange(self.text)
  end
  
  return textbox
  
 lib/gelaxy/textlistbox.lua:
  -- Copyright (C) 2026 redbuttontheare@gmail.com
  --
  -- This program is free software: you can redistribute it and/or modify
  -- it under the terms of the GNU General Public License as published by
  -- the Free Software Foundation, either version 3 of the License, or
  -- (at your option) any later version.
  --
  -- This program is distributed in the hope that it will be useful,
  -- but WITHOUT ANY WARRANTY; without even the implied warranty of
  -- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
  -- GNU General Public License for more details.
  
  local textlistbox = {}
  textlistbox.__index = textlistbox
  
  function textlistbox.new(x, y, width, height, lines)
 local self = setmetatable({}, textlistbox)
 self.x = x
 self.y = y
 self.width = width
 self.height = height
 self.lines = lines or {}
 self.scrollOffset = 0
 self.autoScroll = true
 return self
  end
  
  function textlistbox:setLines(lines)
 self.lines = lines or {}
 self.scrollOffset = 0
  end
  
  function textlistbox:addLine(text)
 table.insert(self.lines, text)
  
 if self.autoScroll then

 local maxOffset = math.max(0, #self.lines - self.height)

 self.scrollOffset = maxOffset
 end
  end
  
  function textlistbox:clear()
 self.lines = {}
 self.scrollOffset = 0
  end
  
  function textlistbox:draw()
 term.setBackgroundColor(colors.black)
 term.setTextColor(colors.white)
  
 for row = 0, self.height - 1 do

 local lineIndex = self.scrollOffset + row + 1

 local text = self.lines[lineIndex] or ""
  

 term.setCursorPos(self.x, self.y + row)
  

 if #text > self.width then
 text = text:sub(1, self.width)

 end

 local padded = text .. string.rep(" ", self.width - #text)

 term.write(padded)
 end
  end
  
  function textlistbox:isClicked(cx, cy)
 return cx >= self.x and cx < self.x + self.width

 and cy >= self.y and cy < self.y + self.height
  end
  
  function textlistbox:handleScroll(direction, cx, cy)
 if not self:isClicked(cx, cy) then

 return false
 end
  
 local maxOffset = math.max(0, #self.lines - self.height)
 self.scrollOffset = self.scrollOffset + direction
 self.scrollOffset = math.max(0, math.min(self.scrollOffset, maxOffset))
  
 return true
  end
  
  return textlistbox
 lib/gelaxy/window.lua:
  -- Copyright (C) 2026 redbuttontheare@gmail.com
  --
  -- This program is free software: you can redistribute it and/or modify
  -- it under the terms of the GNU General Public License as published by
  -- the Free Software Foundation, either version 3 of the License, or
  -- (at your option) any later version.
  --
  -- This program is distributed in the hope that it will be useful,
  -- but WITHOUT ANY WARRANTY; without even the implied warranty of
  -- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
  -- GNU General Public License for more details.
  
  local wm = {}
  
  local nativeTerm = term.current()
  local termW, termH = nativeTerm.getSize()
  
  local tabs = {}
  local nextId = 1
  local focusedId = nil
  
  local function pack(...)
 return { n = select("#", ...), ... }
  end
  
  local function unpackValues(values)
 if not values or values.n == 0 then return end
 return table.unpack(values, 1, values.n)
  end
  
  local function findIndexById(id)
 for i, tab in ipairs(tabs) do

 if tab.id == id then
 return i

 end
 end
 return nil
  end
  
  local function findTabById(id)
 local i = findIndexById(id)
 return i and tabs[i]
  end
  
  local function createTabEnv(path, selfId)
 local env = setmetatable({

 currentTabId = selfId,

 wm = wm
 }, { __index = _ENV })
  
 local baseShell = env.shell or shell
 if baseShell then

 env.shell = setmetatable({
 getRunningProgram = function() return path end

 }, { __index = baseShell })
 end
  
 return env
  end
  
  local function resumeTab(tab, evData)
 if tab.dead then return end
 if coroutine.status(tab.co) == "dead" then

 tab.dead = true

 return
 end
  
 local eventName = evData and evData[1]
 if tab.filter and eventName and eventName ~= tab.filter and eventName ~= "terminate" then

 return
 end
  
 local old = term.redirect(tab.win)
 local results = pack(coroutine.resume(tab.co, unpackValues(evData)))
 term.redirect(old)
  
 local ok = results[1]
  
 if not ok then

 tab.dead = true

 printError("Tab '" .. tab.name .. "' crashed: " .. tostring(results[2]))
 elseif coroutine.status(tab.co) == "dead" then

 tab.dead = true
 else

 tab.filter = results[2]
 end
  end
  
  local function wrapProgram(program, selfId, args)
 return coroutine.create(function()

 if type(program) == "string" then
 local env = createTabEnv(program, selfId)
 local ok, err = pcall(os.run, env, program, unpackValues(args))
 if not ok then
 printError(tostring(err))
 end

 elseif type(program) == "function" then
 local ok, err = pcall(program, selfId, unpackValues(args))
 if not ok then
 printError(tostring(err))
 end

 else
 while true do
 os.pullEvent()
 end

 end
 end)
  end
  
  function wm.createTab(name, program, ...)
 local args = pack(...)
 local win = window.create(nativeTerm, 1, 2, termW, termH - 1, false)
  
 local id = nextId
 nextId = nextId + 1
  
 local tab = {

 id = id,

 name = name,

 co = wrapProgram(program, id, args),

 win = win,

 filter = nil,

 dead = false,
 }
  
 table.insert(tabs, tab)
  
 resumeTab(tab, { n = 0 })
  
 if not focusedId then

 wm.focusTab(id)
 end
  
 return id
  end
  
  local function drawTabBar()
 nativeTerm.setCursorPos(1, 1)
 nativeTerm.setBackgroundColor(colors.black)
 nativeTerm.clearLine()
  
 local x = 1
 for _, tab in ipairs(tabs) do

 local label = " " .. tab.name .. " "
  

 if tab.dead then
 nativeTerm.setBackgroundColor(colors.black)
 nativeTerm.setTextColor(colors.red)

 elseif tab.id == focusedId then
 nativeTerm.setBackgroundColor(colors.white)
 nativeTerm.setTextColor(colors.black)

 else
 nativeTerm.setBackgroundColor(colors.gray)
 nativeTerm.setTextColor(colors.lightGray)

 end
  

 nativeTerm.setCursorPos(x, 1)

 nativeTerm.write(label)
  

 tab.x1 = x

 tab.x2 = x + #label - 1

 x = x + #label
 end
  
 nativeTerm.setBackgroundColor(colors.black)
 nativeTerm.setTextColor(colors.white)
  end
  
  function wm.focusTab(id)
 local tab = findTabById(id)
 if not tab or id == focusedId then return end
  
 local oldTab = focusedId and findTabById(focusedId)
 if oldTab then

 oldTab.win.setVisible(false)
 end
  
 focusedId = id
 tab.win.setVisible(true)
  
 drawTabBar()
  end
  
  local function focusNextAlive(excludeId)
 for _, tab in ipairs(tabs) do

 if not tab.dead and tab.id ~= excludeId then
 wm.focusTab(tab.id)
 return true

 end
 end
 focusedId = nil
 return false
  end
  
  function wm.closeTab(id)
 local index = findIndexById(id)
 if not index then return false end
  
 local tab = tabs[index]
 tab.win.setVisible(false)
 tab.dead = true
  
 table.remove(tabs, index)
  
 if focusedId == id then

 focusedId = nil

 focusNextAlive(id)
 end
  
 drawTabBar()
 return true
  end
  
  local function handleTabBarClick(x)
 for _, tab in ipairs(tabs) do

 if x >= tab.x1 and x <= tab.x2 then
 wm.focusTab(tab.id)
 return

 end
 end
  end
  
  local function translateForTab(evData)
 local name = evData[1]
 if name == "mouse_click" or name == "mouse_up" or name == "mouse_drag" or name == "mouse_scroll" then

 local copy = { n = evData.n }

 for i = 1, evData.n do copy[i] = evData[i] end

 copy[4] = copy[4] - 1  -- y: компенсація рядка панелі вкладок

 return copy
 end
 return evData
  end
  
  local INPUT_EVENTS = {
 mouse_click = true,
 mouse_up = true,
 mouse_drag = true,
 mouse_scroll = true,
 char = true,
 key = true,
 key_up = true,
 paste = true,
  }
  
  function wm.run()
 if #tabs == 0 then

 printError("gelaxy: no tabs to run")

 return
 end
  
 drawTabBar()
  
 while true do

 local evData = pack(os.pullEventRaw())

 local eventName = evData[1]
  

 if eventName == "term_resize" then
 termW, termH = nativeTerm.getSize()
 for _, tab in ipairs(tabs) do
 tab.win.reposition(1, 2, termW, termH - 1)
 resumeTab(tab, evData)
 end
 drawTabBar()
 goto continueLoop

 end
  

 if eventName == "mouse_click" then
 local x, y = evData[3], evData[4]
 if y == 1 then
 handleTabBarClick(x)
 goto continueLoop
 end

 end
  

 if INPUT_EVENTS[eventName] then
 local tab = focusedId and findTabById(focusedId)
 if tab then
 resumeTab(tab, translateForTab(evData))
 end

 else
 for _, tab in ipairs(tabs) do
 resumeTab(tab, evData)
 end

 end
  

 if focusedId then
 local tab = findTabById(focusedId)
 if not tab or tab.dead then
 if not focusNextAlive(focusedId) then
 drawTabBar()
 if #tabs == 0 then
 return
 end
 end
 end

 end
  

 drawTabBar()
  

 ::continueLoop::
 end
  end
  
  return wm
  
 lib/lapi.lua:
  -- Copyright (C) 2026 redbuttontheare@gmail.com
  -- GNU GPL v3.0
  local lapi = {}
  
  function lapi.loadConfig(path)
 local config = {}
 if not fs.exists(path) then return config end
 local file = fs.open(path, "r")
 local line = file.readLine()
 while line do

 if line ~= "" and not string.match(line, "^%s*#") then
 local key, value = string.match(line, "([^=]+)=(.*)")
 if key and value then
 config[string.match(key, "^%s*(.-)%s*$")] = string.match(value, "^%s*(.-)%s*$")
 end

 end

 line = file.readLine()
 end
 file.close()
 return config
  end
  
  function lapi.saveConfig(path, key, value)
 local lines = {}
 local keyFound = false
 
 if fs.exists(path) then

 local file = fs.open(path, "r")

 local line = file.readLine()

 while line do
 if line ~= "" and not string.match(line, "^%s*#") then
 local currentKey = string.match(line, "^%s*([%w_]+)%s*=")
 if currentKey == key then
 line = key .. "=" .. tostring(value)
 keyFound = true
 end
 end
 table.insert(lines, line)
 line = file.readLine()

 end

 file.close()
 end
 
 if not keyFound then 

 table.insert(lines, key .. "=" .. tostring(value)) 
 end
 
 local file = fs.open(path, "w")
 for _, l in ipairs(lines) do 

 file.writeLine(l) 
 end
 file.close()
  end
  
  return lapi
 package.cfg:
  name=ldk
  ver=4.0
  author=lightOS Team
