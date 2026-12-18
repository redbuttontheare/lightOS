public class Console {
    public static void WriteLine(string text) {
        if (text == null) {
            print("");
        } else {
            print(tostring(text));
        }
    }

    public static void Write(string text) {
        if (text != null) {
            write(tostring(text));
        }
    }

    public static string ReadLine() {
        return read();
    }

    public static void Clear() {
        term.clear();
        term.setCursorPos(1, 1);
    }

    public static void SetForegroundColor(int color) {
        if (term.isColor()) {
            term.setTextColor(color);
        }
    }

    public static void SetBackgroundColor(int color) {
        if (term.isColor()) {
            term.setBackgroundColor(color);
        }
    }

    public static void ResetColor() {
        if (term.isColor()) {
            term.setTextColor(colors.white);
            term.setBackgroundColor(colors.black);
        }
    }
}

public class Math {
    public static float PI = 3.141592653589793;
    public static float E = 2.718281828459045;

    public static float Abs(float x) {
        return math.abs(x);
    }

    public static float Sqrt(float x) {
        return math.sqrt(x);
    }

    public static float Sin(float x) {
        return math.sin(x);
    }

    public static float Cos(float x) {
        return math.cos(x);
    }

    public static float Tan(float x) {
        return math.tan(x);
    }

    public static float Floor(float x) {
        return math.floor(x);
    }

    public static float Ceiling(float x) {
        return math.ceil(x);
    }

    public static float Round(float x) {
        return math.floor(x + 0.5);
    }

    public static float Max(float a, float b) {
        return math.max(a, b);
    }

    public static float Min(float a, float b) {
        return math.min(a, b);
    }

    public static float Pow(float x, float y) {
        return x ^ y;
    }

    public static float Clamp(float val, float minVal, float maxVal) {
        if (val < minVal) {
            return minVal;
        }
        if (val > maxVal) {
            return maxVal;
        }
        return val;
    }
}

public class Random {
    public Random() {
        math.randomseed(os.epoch("utc"));
    }

    public int Next(int minVal, int maxVal) {
        if (maxVal == null) {
            if (minVal == null) {
                return math.random(0, 2147483647);
            }
            return math.random(0, minVal - 1);
        }
        return math.random(minVal, maxVal - 1);
    }

    public float NextDouble() {
        return math.random();
    }
}

public class Convert {
    public static int ToInt32(string val) {
        if (val == null) {
            return 0;
        }
        if (type(val) == "boolean") {
            if (val) {
                return 1;
            }
            return 0;
        }
        float num = tonumber(val);
        if (num == null) {
            return 0;
        }
        return math.floor(num);
    }

    public static float ToDouble(string val) {
        if (val == null) {
            return 0.0;
        }
        float num = tonumber(val);
        if (num == null) {
            return 0.0;
        }
        return num;
    }

    public static string ToString(var val) {
        if (val == null) {
            return "";
        }
        return tostring(val);
    }

    public static bool ToBoolean(var val) {
        if (val == null || val == false || val == 0 || val == "" || val == "false" || val == "False") {
            return false;
        }
        return true;
    }
}

public class Environment {
    public static string CurrentDirectory() {
        if (shell != null) {
            return shell.dir();
        }
        return "/";
    }

    public static void SetCurrentDirectory(string path) {
        if (shell != null && fs.exists(path) && fs.isDir(path)) {
            shell.setDir(path);
        }
    }

    public static void Exit(int code) {
        if (code != null && code != 0) {
            printError("Process exited with code " .. tostring(code));
        }
        error("", 0);
    }

    public static int TickCount() {
        return os.epoch("utc");
    }

    public static void Sleep(int milliseconds) {
        sleep(milliseconds / 1000);
    }
}

public class Path {
    public static string Combine(string path1, string path2) {
        return fs.combine(path1, path2);
    }

    public static string GetFileName(string path) {
        return fs.getName(path);
    }

    public static string GetDirectoryName(string path) {
        return fs.getDir(path);
    }

    public static string GetExtension(string path) {
        string name = fs.getName(path);
        string ext = string.match(name, "(%.[^%.]+)$");
        if (ext == null) {
            return "";
        }
        return ext;
    }
}

public class Directory {
    public static bool Exists(string path) {
        return fs.exists(path) && fs.isDir(path);
    }

    public static void CreateDirectory(string path) {
        if (!fs.exists(path)) {
            fs.makeDir(path);
        }
    }

    public static void Delete(string path) {
        if (fs.exists(path) && fs.isDir(path)) {
            fs.delete(path);
        }
    }

    public static void Move(string sourceDir, string destDir) {
        if (fs.exists(sourceDir) && fs.isDir(sourceDir)) {
            fs.move(sourceDir, destDir);
        }
    }

    public static var GetFiles(string path) {
        var result = {};
        if (!fs.exists(path) || !fs.isDir(path)) {
            return result;
        }
        var items = fs.list(path);
        for (int i = 1; i <= #items; i++) {
            string fullPath = fs.combine(path, items[i]);
            if (!fs.isDir(fullPath)) {
                table.insert(result, fullPath);
            }
        }
        return result;
    }

    public static var GetDirectories(string path) {
        var result = {};
        if (!fs.exists(path) || !fs.isDir(path)) {
            return result;
        }
        var items = fs.list(path);
        for (int i = 1; i <= #items; i++) {
            string fullPath = fs.combine(path, items[i]);
            if (fs.isDir(fullPath)) {
                table.insert(result, fullPath);
            }
        }
        return result;
    }

    public static var GetFileSystemEntries(string path) {
        var result = {};
        if (!fs.exists(path) || !fs.isDir(path)) {
            return result;
        }
        var items = fs.list(path);
        for (int i = 1; i <= #items; i++) {
            table.insert(result, fs.combine(path, items[i]));
        }
        return result;
    }
}

public class File {
    public static bool Exists(string path) {
        return fs.exists(path) && !fs.isDir(path);
    }

    public static string ReadAllText(string path) {
        if (!fs.exists(path) || fs.isDir(path)) {
            return null;
        }
        var f = fs.open(path, "r");
        if (f == null) {
            return null;
        }
        string content = f.readAll();
        f.close();
        return content;
    }

    public static bool WriteAllText(string path, string content) {
        string dir = fs.getDir(path);
        if (dir != "" && !fs.exists(dir)) {
            fs.makeDir(dir);
        }
        var f = fs.open(path, "w");
        if (f == null) {
            return false;
        }
        f.write(content);
        f.close();
        return true;
    }

    public static bool AppendAllText(string path, string content) {
        string dir = fs.getDir(path);
        if (dir != "" && !fs.exists(dir)) {
            fs.makeDir(dir);
        }
        var f = fs.open(path, "a");
        if (f == null) {
            return false;
        }
        f.write(content);
        f.close();
        return true;
    }

    public static void Copy(string sourceFile, string destFile, bool overwrite) {
        if (!fs.exists(sourceFile) || fs.isDir(sourceFile)) {
            return;
        }
        if (fs.exists(destFile)) {
            if (overwrite) {
                fs.delete(destFile);
            } else {
                return;
            }
        }
        fs.copy(sourceFile, destFile);
    }

    public static void Move(string sourceFile, string destFile) {
        if (fs.exists(sourceFile) && !fs.isDir(sourceFile)) {
            fs.move(sourceFile, destFile);
        }
    }

    public static void Delete(string path) {
        if (fs.exists(path) && !fs.isDir(path)) {
            fs.delete(path);
        }
    }
}