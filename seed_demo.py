import json
import random
import urllib.request

URL = "https://olfm4efndbi6yruyggovr3ro7y0vwosz.lambda-url.eu-north-1.on.aws/"
GROUP_ID = "SANTA-3K61"

names = [
    "Puppy", "Priya", "Girish", "Chippu", "Appu", "Sheethu",
    "Bunny", "Kunjava", "Indu", "Sandeep", "Shobhana", "Balan",
]

def post(payload):
    req = urllib.request.Request(
        URL,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req) as res:
        return json.loads(res.read().decode("utf-8"))

passkeys = random.SystemRandom().sample(range(10000, 100000), len(names))
saved = {}

for name, code in zip(names, passkeys):
    passkey = str(code)
    res = post({
        "action": "join_group",
        "group_id": GROUP_ID,
        "auth_sub": name.lower(),
        "name": name,
        "passkey": passkey,
    })
    saved[name] = passkey
    print(f"Joined: {name:10s} | Passkey: {passkey} | {res.get('status')}")

with open("passkeys_ctt1.json", "w", encoding="utf-8") as f:
    json.dump(saved, f, indent=2)

print(f"\nDone! 12 members seeded into {GROUP_ID}. Passkeys saved to passkeys_ctt1.json.")