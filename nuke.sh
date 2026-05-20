#!/bin/sh

# Nukes the local python-xrutils container and image
docker stop plattar-xrutils 2>/dev/null || true
docker rm -v plattar-xrutils 2>/dev/null || true
docker rmi ghcr.io/plattar/python-xrutils:latest --force
