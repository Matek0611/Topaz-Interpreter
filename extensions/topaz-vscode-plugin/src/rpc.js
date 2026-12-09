'use strict';

const { spawn } = require('child_process');

class Connection {
  constructor(command, args, cwd, log, onExit) {
    this.pending = new Map();
    this.nextId = 1;
    this.buffer = Buffer.alloc(0);
    this.closed = false;
    this.log = log;

    this.process = spawn(command, args, { cwd, windowsHide: true });
    this.process.stdout.on('data', (data) => this.receive(data));
    this.process.stderr.on('data', (data) => log(data.toString('utf8').trimEnd()));
    this.process.stdin.on('error', (error) => log(`Server input: ${error.message}`));

    const finish = (reason) => {
      if (this.closed) return;
      this.closed = true;
      for (const { reject } of this.pending.values()) reject(new Error('The Topaz language server stopped.'));
      this.pending.clear();
      onExit(reason);
    };
    this.process.on('error', (error) => finish(error.message));
    this.process.on('exit', (code) => finish(`exit code ${code}`));
  }

  receive(data) {
    this.buffer = Buffer.concat([this.buffer, data]);

    for (;;) {
      const split = this.buffer.indexOf('\r\n\r\n');
      if (split < 0) return;

      const header = this.buffer.toString('ascii', 0, split);
      const match = /Content-Length:\s*(\d+)/i.exec(header);
      if (!match) {
        this.buffer = this.buffer.subarray(split + 4);
        continue;
      }

      const end = split + 4 + Number(match[1]);
      if (this.buffer.length < end) return;

      const body = this.buffer.toString('utf8', split + 4, end);
      this.buffer = this.buffer.subarray(end);

      try {
        this.dispatch(JSON.parse(body));
      } catch (error) {
        this.log(`Invalid message from the server: ${error.message}`);
      }
    }
  }

  dispatch(message) {
    const waiting = this.pending.get(message.id);
    if (!waiting) return;
    this.pending.delete(message.id);

    if (message.error) {
      const error = new Error(message.error.message);
      error.code = message.error.code;
      waiting.reject(error);
    } else {
      waiting.resolve(message.result);
    }
  }

  send(message) {
    if (this.closed) return;
    const body = Buffer.from(JSON.stringify({ jsonrpc: '2.0', ...message }), 'utf8');
    this.process.stdin.write(`Content-Length: ${body.length}\r\n\r\n`);
    this.process.stdin.write(body);
  }

  request(method, params) {
    if (this.closed) return Promise.reject(new Error('The Topaz language server stopped.'));
    const id = this.nextId++;
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      this.send({ id, method, params });
    });
  }

  notify(method, params) {
    this.send({ method, params });
  }

  async dispose() {
    if (this.closed) return;
    const timeout = new Promise((resolve) => setTimeout(resolve, 2000));
    try {
      await Promise.race([this.request('shutdown'), timeout]);
      this.notify('exit');
    } catch (error) {
      this.log(`Shutdown: ${error.message}`);
    }
    this.closed = true;
    setTimeout(() => {
      if (this.process.exitCode === null) this.process.kill();
    }, 1000);
  }
}

module.exports = { Connection };
