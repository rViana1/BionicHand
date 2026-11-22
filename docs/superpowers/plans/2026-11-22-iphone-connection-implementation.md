# iPhone Connection Detection Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mostrar no Mac quando a app iPhone está ligada à ponte por Wi-Fi ou por USB tethering.

**Architecture:** O `BridgeServer` passará a emitir estados de sessão apenas depois de receber uma mensagem `hello` válida. A aplicação macOS subscreve esses estados para atualizar o painel, enquanto a aplicação móvel abre o WebSocket, envia `hello` e envia `ping` periodicamente.

**Tech Stack:** Flutter/Dart, `dart:io` WebSocket, `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-11-22-iphone-connection-design.md`

## Global Constraints

- Wi-Fi e USB tethering são ambos ligações IP válidas e usam o mesmo WebSocket.
- Não implementar acesso USB direto ao iPhone nem comandos aos servos.
- A sessão expira após 3 segundos sem atividade.
- O iPhone só é apresentado como ligado após `{"type":"hello","deviceName":"iPhone"}`.

## Review Focus

- Uma ligação WebSocket sem `hello` nunca deve alterar o estado do iPhone; cobrir na tarefa 1.
- Um `hello` inválido não deve identificar a sessão; cobrir na tarefa 1.
- Fechar um socket identificado deve marcar imediatamente o iPhone como desligado; cobrir na tarefa 1.
- Um socket sem atividade deve expirar aos 15 segundos; cobrir na tarefa 1 com relógio injetável.
- A app móvel não deve exibir “ligado” antes de receber `hello_ack`; cobrir na tarefa 3.

---

### Task 1: Sessão identificada no servidor da ponte

**Files:**
- Modify: `bridge/lib/bridge_server.dart`
- Modify: `bridge/test/bridge_server_test.dart`

**Interfaces:**
- Produces: `BridgeClientStatus` com `isConnected`, `deviceName`, `address` e `lastActivity`.
- Produces: `Stream<BridgeClientStatus> get clientStatuses` em `BridgeServer`.
- Consumes: mensagens JSON `hello` e `ping` do WebSocket.

- [ ] **Step 1: Write the failing tests**

```dart
test('identifies an iPhone only after hello and acknowledges it', () async {
  // Liga WebSocket, envia hello e espera hello_ack + estado ligado.
});

test('marks the identified iPhone disconnected when its socket closes', () async {
  // Envia hello, fecha socket e espera estado desligado.
});
```

- [ ] **Step 2: Run the server tests to verify they fail**

Run: `flutter test test/bridge_server_test.dart`

Expected: FAIL because `clientStatuses` e o protocolo `hello` ainda não existem.

- [ ] **Step 3: Implement the session protocol in `BridgeServer`**

Add `BridgeClientStatus`, publish status changes through a broadcast stream,
reply with `hello_ack`, track `lastActivity` on valid client messages and emit
disconnected state on close or inactivity timeout.

- [ ] **Step 4: Run the server tests to verify they pass**

Run: `flutter test test/bridge_server_test.dart`

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add bridge/lib/bridge_server.dart bridge/test/bridge_server_test.dart
git commit -m "feat: track identified iPhone connections"
```

### Task 2: Estado iPhone no painel macOS

**Files:**
- Modify: `bridge/lib/main.dart`
- Modify: `bridge/test/widget_test.dart`

**Interfaces:**
- Consumes: `BridgeServer.clientStatuses` e `BridgeClientStatus` da tarefa 1.
- Produces: percurso e eventos atualizados com nome do iPhone, endereço e última atividade.

- [ ] **Step 1: Write the failing widget test**

```dart
testWidgets('shows a connected iPhone after a bridge client status update', (tester) async {
  // Injeta servidor controlável, publica estado ligado e espera “iPhone ligado”.
});
```

- [ ] **Step 2: Run the widget test to verify it fails**

Run: `flutter test test/widget_test.dart`

Expected: FAIL because the dashboard only reflects whether the server is running.

- [ ] **Step 3: Subscribe the dashboard to client statuses**

Store the latest status in `_BridgeHomePageState`, add events on state
transitions, render `iPhone ligado` with address and “última atividade”; retain
`A aguardar ligação` when no identified client exists.

- [ ] **Step 4: Run the widget test to verify it passes**

Run: `flutter test test/widget_test.dart`

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add bridge/lib/main.dart bridge/test/widget_test.dart
git commit -m "feat: show iPhone connection status in bridge"
```

### Task 3: Cliente persistente na app iPhone

**Files:**
- Create: `mobile/lib/bridge_connection.dart`
- Modify: `mobile/lib/main.dart`
- Modify: `mobile/pubspec.yaml`
- Modify: `mobile/test/widget_test.dart`

**Interfaces:**
- Consumes: endereço do Mac configurado na prova inicial e protocolo da tarefa 1.
- Produces: `BridgeConnection` com estado `disconnected`, `connecting` ou `connected`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('shows disconnected state until the bridge acknowledges hello', (tester) async {
  // Usa uma ligação fake e espera “Sem ligação”.
});

test('sends hello before periodic pings', () async {
  // Usa servidor loopback e verifica ordem de mensagens.
});
```

- [ ] **Step 2: Run the mobile tests to verify they fail**

Run: `flutter test`

Expected: FAIL because no `BridgeConnection` or live connection state exists.

- [ ] **Step 3: Implement `BridgeConnection`**

Use `WebSocket.connect`, send `hello`, wait for `hello_ack`, then send a
`ping` every second. Expose lifecycle-safe status changes to the home page
and close the socket/timer on disposal.

- [ ] **Step 4: Update the home screen**

Replace the simulated connection badge and desktop metric with data from
`BridgeConnection`; preserve a useful disconnected state when the configured
Mac address cannot be reached.

- [ ] **Step 5: Run and verify the mobile tests**

Run: `flutter test && flutter analyze`

Expected: PASS with no analysis issues.

- [ ] **Step 6: Commit**

```bash
git add mobile/lib mobile/pubspec.yaml mobile/test/widget_test.dart
git commit -m "feat: connect iPhone app to bridge"
```

### Task 4: Integração local e documentação de uso

**Files:**
- Modify: `docs/phase-1-local-network-validation.md`
- Modify: `docs/superpowers/specs/2026-11-22-iphone-connection-design.md`

**Interfaces:**
- Consumes: bridge dashboard and mobile client from tasks 1–3.
- Produces: repeatable instructions for Wi-Fi and USB tethering validation.

- [ ] **Step 1: Add validation instructions**

Document how to start the Mac bridge, configure the Mac address in the mobile
app, verify `iPhone ligado`, and repeat using Personal Hotspot USB tethering.

- [ ] **Step 2: Verify all projects**

Run: `cd bridge && flutter test && flutter analyze && flutter build macos --debug`

Run: `cd mobile && flutter test && flutter analyze && flutter build ios --simulator`

Expected: all commands succeed.

- [ ] **Step 3: Commit**

```bash
git add docs
git commit -m "docs: add iPhone bridge validation guide"
```
