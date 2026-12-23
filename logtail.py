"""Follow a profile's latest.log for the lifetime of the live log panel."""
import json
import os
import re
import stat
import sys
import time

import engine


WINDOW = 128 * 1024
ANSI = re.compile(r'\x1b\[[0-9;]*[a-zA-Z]')
SECRET = re.compile(
    r'''(?i)(\b(?:access[_-]?token|refresh[_-]?token|client[_-]?secret|authorization|password)\b["']?[\s:=]+(?:Bearer\s+)?["']?)[^\s"',}]+'''
)


class LogTail:
    def __init__(self, folder):
        self.path = folder/'logs/latest.log'
        self.state = None
        self.identity = None
        self.offset = 0
        self.marker = b''
        self.partial = b''

    def poll(self):
        try:
            if self.path.parent.is_symlink() or self.path.is_symlink():
                raise OSError('Unsafe log path')
            with open(self.path,'rb', opener=lambda p,flags: os.open(
                    p, flags | os.O_NOFOLLOW | os.O_NONBLOCK)) as stream:
                info = os.fstat(stream.fileno())
                if not stat.S_ISREG(info.st_mode):
                    raise OSError('Not a log file')
                return self.read(stream,info)
        except FileNotFoundError:
            state = 'waiting'
        except OSError:
            state = 'error'
        if self.state != state:
            self.identity = None
            self.state = state
            return dict(reset=True,state=state,lines=[])

    def read(self,stream,info):
        identity = (info.st_dev,info.st_ino)
        # Some loggers truncate the old file in place, keeping the inode.
        reset = identity!=self.identity or info.st_size<self.offset or info.st_size-self.offset>WINDOW
        if not reset and self.marker:
            stream.seek(self.offset-len(self.marker))
            reset = stream.read(len(self.marker))!=self.marker
        if reset:
            self.partial = b''
            self.offset = max(0,info.st_size-WINDOW)
        stream.seek(self.offset)
        chunk = stream.read(WINDOW)
        if not chunk and not reset:
            return None
        self.identity = identity
        self.state = 'ready'
        self.offset = stream.tell()
        self.marker = chunk[-32:]
        if reset and self.offset>len(chunk):
            chunk = chunk.partition(b'\n')[2]
        rows = (self.partial+chunk).split(b'\n')
        self.partial = rows.pop()[:8192]
        lines = []
        for raw in rows[-500:]:
            text = ANSI.sub('',raw[:8192].decode('utf-8','replace').rstrip('\r'))
            lines.append(SECRET.sub(r'\1[redacted]',text))
        return dict(reset=reset,state=self.state,lines=lines)


if __name__=='__main__':
    variant,version = sys.argv[1].split(':')
    if not engine.is_geni(variant) or version not in engine.VERSIONS:
        sys.exit(1)
    tail = LogTail(engine.instance(version,variant))
    while True:
        event = tail.poll()
        if event is not None:
            print(json.dumps(event),flush=True)
        time.sleep(0.4)
