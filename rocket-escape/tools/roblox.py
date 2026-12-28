#!/usr/bin/env python3
"""Roblox Open Cloud: publish the built place and run Luau on a real Roblox server.

  python3 tools/roblox.py save      uploads RocketEscape.rbxl as a new version without publishing it
  python3 tools/roblox.py publish   the same, but players get it
  python3 tools/roblox.py test [version]   runs tests/cloud.luau in the published (or the given) version
  python3 tools/roblox.py engine [part]... plays the game on a server: tests/engine.luau in an unpublished test build,
                                           a part is a name or name@width x height, for example windows@667x375

The API key is never kept here: set ROBLOX_API_KEY, or let a proxy add the x-api-key header.
"""
import json, os, shutil, subprocess, sys, tempfile, threading, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UNIVERSE, PLACE = 10795597637, 126770486912450
API = "https://apis.roblox.com/"
GAME = os.path.join(ROOT, "RocketEscape.rbxl")
# Screens without the cutout: a phone, the smallest phone, a tablet, a computer.
PHONE, SMALL, TABLET, PC = "750x402", "667x375", "1180x820", "1280x720"
PARTS = [f"{part}@{PHONE}" for part in ("first", "windows", "english", "buying", "pets", "events", "trial", "others", "story")]
PARTS += [f"{part}{i}@{PHONE}" for part, count in (("worlds", 6), ("rockets", 12)) for i in range(1, count + 1)]
PARTS += [f"{part}@{screen}" for screen in (SMALL, TABLET, PC) for part in ("first", "windows", "english", "pets")]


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
    place += f"places/{PLACE}/" + (f"versions/{version}/" if version else "")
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


def test(version=None):
    with open(os.path.join(ROOT, "tests/cloud.luau"), encoding="utf-8") as file:
        result = run(file.read(), version)[0]
    print(json.dumps(result, indent=2, ensure_ascii=False))
    if result["errors"] or result["logs"]:
        sys.exit(1)


def build_test(folder):
    """The game plus the sources of its scripts as text: a session cannot run LocalScripts, tests/engine.luau loads them itself."""
    sources = os.path.join(folder, "Sources")
    for top, _, files in os.walk(os.path.join(ROOT, "src")):
        target = os.path.join(sources, os.path.relpath(top, os.path.join(ROOT, "src")))
        os.makedirs(target, exist_ok=True)
        for name in files:
            shutil.copy(os.path.join(top, name), os.path.join(target, name.split(".")[0] + ".txt"))
    with open(os.path.join(ROOT, "default.project.json"), encoding="utf-8") as file:
        project = json.load(file)

    def absolute(node):
        for name, value in node.items():
            if name == "$path":
                node[name] = os.path.join(ROOT, value)
            elif isinstance(value, dict) and name != "$properties":
                absolute(value)

    absolute(project["tree"])
    project["tree"]["ReplicatedStorage"]["Sources"] = {"$path": sources}
    project["tree"]["ServerScriptService"]["$properties"] = {"LoadStringEnabled": True}
    with open(os.path.join(folder, "engine.project.json"), "w", encoding="utf-8") as file:
        json.dump(project, file)
    place = os.path.join(folder, "engine.rbxl")
    subprocess.run(["rojo", "build", file.name, "-o", place], check=True, capture_output=True)
    return place


def engine(*wanted):
    with tempfile.TemporaryDirectory() as folder:
        version = upload(False, build_test(folder))
    with open(os.path.join(ROOT, "tests/engine.luau"), encoding="utf-8") as file:
        source = file.read()
    failed = []

    def play(name):
        part, _, screen = name.partition("@")
        width, height = (screen or PHONE).split("x")
        script = source.replace("{PART}", part).replace("{WIDTH}", width).replace("{HEIGHT}", height)
        began = time.time()
        try:
            result = run(script, version, timeout="280s")[0]
        except SystemExit as problem:
            result = {"errors": [str(problem)]}
        problems = result.get("errors", []) + result.get("layout", [])
        if problems:
            failed.append(name)
        report = {key: value for key, value in result.items() if key not in ("done", "errors", "layout")}
        print(f"{'FAIL' if problems else 'ok  '} {name}: {len(result.get('done', []))} steps, {time.time() - began:.0f} s",
              json.dumps(report, ensure_ascii=False), *problems, sep="\n     ", flush=True)

    threads = [threading.Thread(target=play, args=(name,)) for name in wanted or PARTS]
    for number, thread in enumerate(threads):
        if number and number % 5 == 0:
            time.sleep(58)  # five sessions a minute are allowed
        thread.start()
        time.sleep(1)
    for thread in threads:
        thread.join()
    # The newest saved version is always the game itself, not the test build.
    subprocess.run(["rojo", "build", ROOT, "-o", GAME], check=True, capture_output=True)
    upload(False)
    if failed:
        sys.exit(f"failed: {', '.join(failed)}")


if __name__ == "__main__":
    command, *rest = sys.argv[1:]
    if command == "test":
        test(*rest)
    elif command == "engine":
        engine(*rest)
    else:
        upload({"save": False, "publish": True}[command])
