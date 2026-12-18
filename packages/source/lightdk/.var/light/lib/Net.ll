public class Downloader {
    public static bool Get(string url, string savePath) {
        string uniqueId = tostring(os.epoch("utc"));
        string sep = "?";
        if (string.find(url, "?", 1, true) != null) {
            sep = "&";
        }
        string fullUrl = url + sep + "nocache=" + uniqueId;

        var headers = { ["Cache-Control"] = "no-cache, no-store, must-revalidate", ["Pragma"] = "no-cache", ["Expires"] = "0", ["User-Agent"] = "ComputerCraft-lightOS-" + uniqueId };
        var response = http.get({ url = fullUrl, headers = headers });

        if (response == null) {
            return false;
        }

        string code = response.readAll();
        response.close();

        var f = fs.open(savePath, "w");
        if (f == null) {
            return false;
        }

        f.write(code);
        f.close();

        return true;
    }
}
