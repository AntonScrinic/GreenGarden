"""GreenGarden entities, using the course template's auth, errors and pagination."""
from datetime import datetime, timezone
from typing import Optional

from fastapi import APIRouter, Depends, Request, Response

from .auth import require_auth
from .db import conn
from .errors import json_response, not_found, read_json_body, string_field, validation_error
from .notes import _int_or

router = APIRouter()


def plant_json(row):
    return {"id": row["id"], "userId": row["user_id"], "name": row["name"],
            "species": row["species"], "photoUrl": row["photo_url"],
            "wateringIntervalDays": row["watering_interval_days"]}


def log_json(row):
    return {"id": row["id"], "plantId": row["plant_id"], "date": row["date"], "note": row["note"]}


def reminder_json(row):
    return {"id": row["id"], "plantId": row["plant_id"], "type": row["type"],
            "dueDate": row["due_date"], "isDone": bool(row["is_done"])}


def find_plant(user_id, plant_id):
    row = conn.execute("SELECT * FROM plants WHERE id = ? AND user_id = ?", (plant_id, user_id)).fetchone()
    if row is None:
        raise not_found("Plant not found")
    return row


def find_child(table, user_id, item_id):
    # table is a fixed internal name, never request input.
    row = conn.execute(f"SELECT c.* FROM {table} c JOIN plants p ON p.id = c.plant_id "
                       "WHERE c.id = ? AND p.user_id = ?", (item_id, user_id)).fetchone()
    if row is None:
        raise not_found("Record not found")
    return row


async def body_object(request):
    body = await read_json_body(request)
    if body is None:
        raise validation_error("Body must be a JSON object")
    return body


def plant_fields(body):
    name = string_field(body, "name")
    interval = body.get("wateringIntervalDays")
    species = body.get("species", "")
    photo = body.get("photoUrl")
    if name is None:
        raise validation_error("Plant name is required")
    if type(interval) is not int or interval < 1:
        raise validation_error("Watering interval must be at least 1 day")
    if not isinstance(species, str) or (photo is not None and not isinstance(photo, str)):
        raise validation_error("Invalid species or photo URL")
    return name, species.strip(), photo, interval


def timestamp(body, field):
    value = body.get(field)
    if not isinstance(value, str):
        raise validation_error(f"{field} must be an ISO-8601 date")
    try:
        parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError:
        raise validation_error(f"{field} must be an ISO-8601 date")
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=timezone.utc)
    return parsed.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")


def parent_id(user_id, body):
    value = body.get("plantId")
    if isinstance(value, bool) or not isinstance(value, (str, int)):
        raise validation_error("plantId is required")
    return find_plant(user_id, value)["id"]


def paginated(request, select, where, args, serialize, order):
    page = max(_int_or(request.query_params.get("page"), 1), 1)
    limit = min(max(_int_or(request.query_params.get("limit"), 20), 1), 100)
    total = conn.execute("SELECT COUNT(*) AS n " + select + " WHERE " + where, args).fetchone()["n"]
    rows = conn.execute("SELECT c.* " + select + " WHERE " + where + " ORDER BY " + order + " LIMIT ? OFFSET ?",
                        (*args, limit, (page - 1) * limit)).fetchall()
    return json_response({"items": [serialize(row) for row in rows], "page": page, "limit": limit, "total": total})


@router.get("/plants")
async def plants(request: Request, user_id: int = Depends(require_auth)):
    term = "%" + request.query_params.get("search", "") + "%"
    return paginated(request, "FROM plants c", "c.user_id = ? AND (c.name LIKE ? OR c.species LIKE ?)",
                     (user_id, term, term), plant_json, "c.id DESC")


@router.post("/plants")
async def create_plant(request: Request, user_id: int = Depends(require_auth)):
    fields = plant_fields(await body_object(request))
    cursor = conn.execute("INSERT INTO plants(user_id, name, species, photo_url, watering_interval_days) VALUES (?, ?, ?, ?, ?)",
                          (user_id, *fields))
    return json_response(plant_json(find_plant(user_id, cursor.lastrowid)), status=201)


@router.get("/plants/{plant_id}")
async def plant(plant_id: str, user_id: int = Depends(require_auth)):
    return json_response(plant_json(find_plant(user_id, plant_id)))


@router.put("/plants/{plant_id}")
async def update_plant(plant_id: str, request: Request, user_id: int = Depends(require_auth)):
    find_plant(user_id, plant_id)
    fields = plant_fields(await body_object(request))
    conn.execute("UPDATE plants SET name=?, species=?, photo_url=?, watering_interval_days=? WHERE id=? AND user_id=?",
                 (*fields, plant_id, user_id))
    return json_response(plant_json(find_plant(user_id, plant_id)))


@router.delete("/plants/{plant_id}")
async def delete_plant(plant_id: str, user_id: int = Depends(require_auth)):
    find_plant(user_id, plant_id)
    conn.execute("DELETE FROM plants WHERE id=? AND user_id=?", (plant_id, user_id))
    return Response(status_code=204)


def child_list(request, user_id, table, serialize, order, search_column):
    where = "p.user_id = ?"
    args = [user_id]
    plant_id = request.query_params.get("plantId")
    if plant_id is not None:
        find_plant(user_id, plant_id)
        where += " AND c.plant_id = ?"
        args.append(plant_id)
    where += f" AND COALESCE(c.{search_column}, '') LIKE ?"
    args.append("%" + request.query_params.get("search", "") + "%")
    return paginated(request, f"FROM {table} c JOIN plants p ON c.plant_id=p.id", where, args, serialize, order)


@router.get("/watering-logs")
async def logs(request: Request, user_id: int = Depends(require_auth)):
    return child_list(request, user_id, "watering_logs", log_json, "c.date DESC, c.id DESC", "note")


@router.post("/watering-logs")
async def create_log(request: Request, user_id: int = Depends(require_auth)):
    body = await body_object(request)
    plant_id = parent_id(user_id, body)
    date = timestamp(body, "date")
    note = body.get("note")
    if note is not None and not isinstance(note, str):
        raise validation_error("note must be a string")
    cursor = conn.execute("INSERT INTO watering_logs(plant_id, date, note) VALUES (?, ?, ?)", (plant_id, date, note))
    return json_response(log_json(find_child("watering_logs", user_id, cursor.lastrowid)), status=201)


@router.delete("/watering-logs/{log_id}")
async def delete_log(log_id: str, user_id: int = Depends(require_auth)):
    row = find_child("watering_logs", user_id, log_id)
    conn.execute("DELETE FROM watering_logs WHERE id=?", (row["id"],))
    return Response(status_code=204)


def reminder_fields(user_id, body):
    plant_id = parent_id(user_id, body)
    kind = body.get("type")
    done = body.get("isDone", False)
    if kind not in ("watering", "fertilizing", "repotting", "other") or type(done) is not bool:
        raise validation_error("Invalid reminder type or status")
    return plant_id, kind, timestamp(body, "dueDate"), int(done)


@router.get("/reminders")
async def reminders(request: Request, user_id: int = Depends(require_auth)):
    return child_list(request, user_id, "reminders", reminder_json, "c.due_date, c.id", "type")


@router.post("/reminders")
async def create_reminder(request: Request, user_id: int = Depends(require_auth)):
    fields = reminder_fields(user_id, await body_object(request))
    cursor = conn.execute("INSERT INTO reminders(plant_id, type, due_date, is_done) VALUES (?, ?, ?, ?)", fields)
    return json_response(reminder_json(find_child("reminders", user_id, cursor.lastrowid)), status=201)


@router.get("/reminders/{reminder_id}")
async def reminder(reminder_id: str, user_id: int = Depends(require_auth)):
    return json_response(reminder_json(find_child("reminders", user_id, reminder_id)))


@router.put("/reminders/{reminder_id}")
async def update_reminder(reminder_id: str, request: Request, user_id: int = Depends(require_auth)):
    find_child("reminders", user_id, reminder_id)
    fields = reminder_fields(user_id, await body_object(request))
    conn.execute("UPDATE reminders SET plant_id=?, type=?, due_date=?, is_done=? WHERE id=?", (*fields, reminder_id))
    return json_response(reminder_json(find_child("reminders", user_id, reminder_id)))


@router.delete("/reminders/{reminder_id}")
async def delete_reminder(reminder_id: str, user_id: int = Depends(require_auth)):
    row = find_child("reminders", user_id, reminder_id)
    conn.execute("DELETE FROM reminders WHERE id=?", (row["id"],))
    return Response(status_code=204)
