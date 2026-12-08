<?php
// PGDA Phil - Messages controller

declare(strict_types=1);

require_once __DIR__ . '/../lib/Response.php';

class MessageController
{
    private PDO $pdo;
    private Auth $auth;
    private array $user;

    public function __construct(PDO $pdo, Auth $auth, array $user)
    {
        $this->pdo = $pdo;
        $this->auth = $auth;
        $this->user = $user;
    }

    public function list(): void
    {
        if ($this->user['role'] === 'admin') {
            $stmt = $this->pdo->query(
                'SELECT m.id, m.text, m.created_at
                 FROM messages m
                 ORDER BY m.created_at DESC'
            );
            $rows = $stmt->fetchAll();
            $out = [];
            foreach ($rows as $r) {
                $recipients = $this->recipientStudentIds((int)$r['id']);
                $out[] = [
                    'id' => (int)$r['id'],
                    'text' => $r['text'],
                    'created_at' => $r['created_at'],
                    'student_ids' => $recipients,
                    'recipient_count' => count($recipients),
                ];
            }
            Response::ok(['messages' => $out]);
        } else {
            $studentId = $this->user['student_id'] ?? null;
            if ($studentId === null) {
                Response::notFound('Student profile not found.');
            }
            $stmt = $this->pdo->prepare(
                'SELECT m.id, m.text, m.created_at
                 FROM messages m
                 JOIN message_recipients mr ON mr.message_id = m.id
                 WHERE mr.student_id = ?
                 ORDER BY m.created_at DESC'
            );
            $stmt->execute([$studentId]);
            $rows = $stmt->fetchAll();
            $responded = $this->hasResponded((int)$studentId);
            Response::ok([
                'messages' => array_map(fn($r) => [
                    'id' => (int)$r['id'],
                    'text' => $r['text'],
                    'created_at' => $r['created_at'],
                    'student_ids' => [$studentId],
                ], $rows),
                'has_responded' => $responded,
            ]);
        }
    }

    public function create(): void
    {
        $this->auth->requireAdmin();

        $data = parseBody();
        $text = trim($data['text'] ?? '');
        $ids  = $data['student_ids'] ?? [];

        if ($text === '') {
            Response::badRequest('Message text is required.');
        }
        if (!is_array($ids) || count($ids) === 0) {
            Response::badRequest('Select at least one student.');
        }

        $this->pdo->beginTransaction();
        try {
            $stmt = $this->pdo->prepare('INSERT INTO messages (text, created_at) VALUES (?, NOW())');
            $stmt->execute([$text]);
            $messageId = (int)$this->pdo->lastInsertId();

            $recipient = $this->pdo->prepare(
                'INSERT INTO message_recipients (message_id, student_id) VALUES (?, ?)'
            );
            foreach ($ids as $studentId) {
                $recipient->execute([$messageId, (int)$studentId]);
            }
            $this->pdo->commit();
        } catch (Throwable $e) {
            $this->pdo->rollBack();
            throw $e;
        }

        Response::ok([
            'message' => [
                'id' => $messageId,
                'text' => $text,
                'student_ids' => array_map('intval', $ids),
            ],
        ], 'Message sent to ' . count($ids) . ' student(s).');
    }

    public function respond(int $messageId): void
    {
        if ($this->user['role'] !== 'student') {
            Response::forbidden('Student access required.');
        }
        $studentId = $this->user['student_id'] ?? null;
        if ($studentId === null) {
            Response::notFound('Student profile not found.');
        }

        // verify message was sent to this student
        $stmt = $this->pdo->prepare(
            'SELECT 1 FROM message_recipients WHERE message_id = ? AND student_id = ? LIMIT 1'
        );
        $stmt->execute([$messageId, $studentId]);
        if ($stmt->fetch() === false) {
            Response::notFound('Message not found or not sent to you.');
        }

        if ($this->hasResponded((int)$studentId)) {
            Response::badRequest('You have already sent a response.');
        }

        $data = parseBody();
        $response = trim($data['response'] ?? '');
        if ($response === '') {
            Response::badRequest('Response text is required.');
        }

        $this->pdo->beginTransaction();
        try {
            $this->pdo->prepare(
                'INSERT INTO student_responses (student_id, response) VALUES (?, ?)'
            )->execute([$studentId, $response]);
            $this->pdo->commit();
        } catch (Throwable $e) {
            $this->pdo->rollBack();
            throw $e;
        }

        Response::ok([], 'Your response has been sent.');
    }

    private function recipientStudentIds(int $messageId): array
    {
        $stmt = $this->pdo->prepare(
            'SELECT student_id FROM message_recipients WHERE message_id = ?'
        );
        $stmt->execute([$messageId]);
        return array_map('intval', array_column($stmt->fetchAll(), 'student_id'));
    }

    private function hasResponded(int $studentId): bool
    {
        $stmt = $this->pdo->prepare('SELECT 1 FROM student_responses WHERE student_id = ? LIMIT 1');
        $stmt->execute([$studentId]);
        return $stmt->fetch() !== false;
    }
}
