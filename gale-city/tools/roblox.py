#!/usr/bin/env python3
"""Roblox Open Cloud: publish the built place and run Luau on a real Roblox server.

  python3 tools/roblox.py engine [width x height]...   plays the game in a session: tests/engine.luau, nothing is saved
  python3 tools/roblox.py save      uploads GaleCity.rbxl as a new version without publishing it
  python3 tools/roblox.py publish   the same, but players get it

save and publish write into the place of GALE_PLACE (the id of an own empty game) and never into the place of another
game: SESSION below only lends a server for models and tests.
The API key is never kept here: set ROBLOX_API_KEY, or let a proxy add the x-api-key header.
"""
import json, os, re, subprocess, sys, tempfile, threading, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UNIVERSE, SESSION = 10795597637, 126770486912450  # sessions of Luau run here, no version is ever uploaded to it
PLACE = os.environ.get("GALE_PLACE", "")
API = "https://apis.roblox.com/"
GAME = os.path.join(ROOT, "GaleCity.rbxl")
SCREENS = ("750x402", "667x375", "1180x820", "1280x720")  # a phone, the smallest phone, a tablet, a computer


def curl(*args, data=None, **more):
    return subprocess.run(["curl", "-sS", "-m", "180", *args], input=data, capture_output=True, check=True, **more).stdout


def call(path, *args, body=None):
    command = [API + path, "-w", "\n%{http_code}", *args]
    if body is not None:
        command += ["-X", "POST", "-H", "Content-Type: application/json", "-d", "@-"]
    sent = json.dumps(body).encode() if body is not None else None
    key = os.environ.get("ROBLOX_API_KEY")
    for _ in range(12):
        if key:  # as a file, so the key is not visible in the process list
            read, write = os.pipe()
            os.write(write, f"x-api-key: {key}".encode())
            os.close(write)
            answer = curl(*command, "-H", f"@/dev/fd/{read}", data=sent, pass_fds=(read,))
            os.close(read)
        else:
            answer = curl(*command, data=sent)
        text, _, status = answer.rpartition(b"\n")
        # only a few calls a minute are allowed; an upload is never sent twice
        if status != b"429" and (not status.startswith(b"5") or "PATCH" in args):
            break
        time.sleep(10)
    try:
        data = json.loads(text or b"{}")
    except ValueError:
        sys.exit(f"Roblox answered {path} with {status.decode()} and no data")
    if data.get("errors") or "code" in data or not status.startswith(b"2"):
        sys.exit(f"Roblox refused {path}: {status.decode()} {text.decode()}")
    return data


def upload(published, file=GAME):
    if not PLACE.isdigit() or int(PLACE) == SESSION:
        sys.exit("set GALE_PLACE to the id of the place of this game")
    request = json.dumps({"assetId": PLACE, "assetType": "Place", "published": published})
    operation = call(f"assets/v1/assets/{PLACE}", "-X", "PATCH", "--form-string", f"request={request}",
                     "-F", f"fileContent=@{file};type=application/octet-stream")
    for _ in range(60):
        if operation.get("done"):
            break
        time.sleep(2)
        operation = call(f"assets/v1/operations/{operation['operationId']}")
    result = operation.get("response")
    if not result:
        sys.exit(f"not uploaded: {operation}")
    print("published" if result.get("isPublished") else "saved, not published", "- version", result["revisionId"])
    return result["revisionId"]


def run(script, version=None, data=None, output=None, timeout="120s"):
    """Runs Luau in the place. data: bytes for the script, output: file for the bytes it returns."""
    body = {"script": script, "timeout": timeout}
    place = f"cloud/v2/universes/{UNIVERSE}/"
    if data is not None:
        slot = call(place + "luau-execution-session-task-binary-inputs", body={"size": len(data)})
        curl("-X", "PUT", "-H", "Content-Type: application/octet-stream", "--data-binary", "@-", slot["uploadUri"], data=data)
        body["binaryInput"] = slot["path"]
    if output:
        body["enableBinaryOutput"] = True
    place += f"places/{SESSION}/" + (f"versions/{version}/" if version else "")
    task = call(place + "luau-execution-session-tasks", body=body)
    path = "cloud/v2/" + task["path"]
    for _ in range(150):
        if task["state"] not in ("QUEUED", "PROCESSING"):
            break
        time.sleep(2)
        task = call(path)
    if task["state"] != "COMPLETE":
        sys.exit(f"{task['state']}: {task.get('error')}")
    if output:
        with open(output, "wb") as file:
            file.write(curl(task["binaryOutputUri"]))
    return task["output"]["results"]


def pack(folder):
    """The scripts, models and the map as one file. Every script takes `game` from the module Env (tests/engine.luau)."""
    def copy(source, target, side):
        for top, _, files in os.walk(os.path.join(ROOT, "src", source)):
            place = os.path.join(target, os.path.relpath(top, os.path.join(ROOT, "src", source)))
            os.makedirs(place, exist_ok=True)
            for name in files:
                with open(os.path.join(top, name), encoding="utf-8") as file:
                    text = file.read()
                main = name.startswith("Main.")
                if name == "Net.luau":
                    text = "return ENV.net\n"
                text = text.replace("probe.AbsoluteSize", "ENV.screen")
                text = text.replace("UDim2.fromScale(1 / Kit.scale, 1 / Kit.scale)", "UDim2.fromOffset(ENV.screen.X / Kit.scale, ENV.screen.Y / Kit.scale)")
                text = re.sub(r"([\w.]+)\.Activated:Connect\(", r"ENV.clicked(\1):Connect(", text)
                head = 'local ENV = (require :: any)(script:FindFirstAncestor("GaleCity").Env); local game = ENV.%s; ' % side
                with open(os.path.join(place, "Main.luau" if main else name), "w", encoding="utf-8") as file:
                    file.write(head + text + ("\nreturn true\n" if main else ""))

    for side, source in (("Server", "server"), ("Client", "client")):
        copy("shared", os.path.join(folder, side, "Shared"), side)
        copy(source, os.path.join(folder, side, side), side)
    with open(os.path.join(folder, "Env.luau"), "w") as file:
        file.write("return {}\n")
    project = {"name": "GaleCity", "tree": {"$className": "Folder", **{name: {"$path": os.path.join(folder, name)} for name in ("Server", "Client", "Env.luau")},
               "Models": {"$path": os.path.join(ROOT, "assets/models")}, "Map": {"$path": os.path.join(ROOT, "assets/Map.rbxm")}}}
    project["tree"]["Env"] = project["tree"].pop("Env.luau")
    with open(os.path.join(folder, "pack.project.json"), "w") as file:
        json.dump(project, file)
    target = os.path.join(folder, "pack.rbxm")
    subprocess.run(["rojo", "build", file.name, "-o", target], check=True, capture_output=True)
    with open(target, "rb") as file:
        return file.read()


def engine(*wanted):
    with tempfile.TemporaryDirectory() as folder:
        data = pack(folder)
    with open(os.path.join(ROOT, "tests/engine.luau"), encoding="utf-8") as file:
        source = file.read()
    failed = []

    def play(screen):
        width, height = screen.split("x")
        try:
            result = run(source.replace("{WIDTH}", width).replace("{HEIGHT}", height), data=data, timeout="280s")[0]
        except SystemExit as problem:
            result = {"errors": [str(problem)]}
        problems = result.get("errors", []) + result.get("layout", [])
        if problems:
            failed.append(screen)
        report = {key: value for key, value in result.items() if key not in ("done", "errors", "layout")}
        print(f"{'FAIL' if problems else 'ok  '} {screen}: {len(result.get('done', []))} checks", json.dumps(report), *problems, sep="\n     ", flush=True)

    threads = [threading.Thread(target=play, args=(screen,)) for screen in wanted or SCREENS]
    for thread in threads:
        thread.start()
        time.sleep(1)
    for thread in threads:
        thread.join()
    if failed:
        sys.exit(f"failed: {', '.join(failed)}")


if __name__ == "__main__":
    command, *rest = sys.argv[1:]
    if command == "engine":
        engine(*rest)
    else:
        upload({"save": False, "publish": True}[command])
