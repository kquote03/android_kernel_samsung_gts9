#!/usr/bin/env python3
import argparse
import os
import struct
import sys


DT_TABLE_MAGIC = 0xD7B7AB1E
HEADER_SIZE = 32
ENTRY_SIZE = 32
VERSION = 0


def align(value, alignment):
    return ((value + alignment - 1) // alignment) * alignment


def create_image(output, page_size, inputs):
    entries_offset = HEADER_SIZE
    data_offset = align(HEADER_SIZE + ENTRY_SIZE * len(inputs), page_size)
    entries = []
    payload = bytearray()
    current_offset = data_offset

    for path in inputs:
        with open(path, "rb") as f:
            data = f.read()

        payload_padding = current_offset - (data_offset + len(payload))
        if payload_padding:
            payload.extend(b"\0" * payload_padding)

        entries.append((len(data), current_offset, 0, 0, 0, 0, 0, 0))
        payload.extend(data)
        current_offset = align(current_offset + len(data), page_size)

    total_size = data_offset + len(payload)
    header = struct.pack(
        ">8I",
        DT_TABLE_MAGIC,
        total_size,
        HEADER_SIZE,
        ENTRY_SIZE,
        len(inputs),
        entries_offset,
        page_size,
        VERSION,
    )

    with open(output, "wb") as out:
        out.write(header)
        for entry in entries:
            out.write(struct.pack(">8I", *entry))
        out.write(b"\0" * (data_offset - out.tell()))
        out.write(payload)


def main(argv):
    parser = argparse.ArgumentParser()
    subparsers = parser.add_subparsers(dest="command", required=True)
    create = subparsers.add_parser("create")
    create.add_argument("output")
    create.add_argument("--page_size", type=int, default=4096)
    create.add_argument("inputs", nargs="+")
    args = parser.parse_args(argv)

    if args.command == "create":
        create_image(args.output, args.page_size, args.inputs)


if __name__ == "__main__":
    main(sys.argv[1:])
