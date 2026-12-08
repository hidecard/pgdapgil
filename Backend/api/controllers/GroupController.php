<?php
// PGDA Phil - Groups controller (admin manages student groups,
// any signed-in user can see the group list)

declare(strict_types=1);

require_once __DIR__ . '/../lib/Response.php';

class GroupController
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

    /** Group list with members and totals (any signed-in user). */
    public function list(): void
    {
        $this->auth->requireAuth();
        $stmt = $this->pdo->query('SELECT id FROM groups ORDER BY name ASC');
        $groups = [];
        foreach ($stmt->fetchAll() as $row) {
            $group = $this->loadGroup((int)$row['id']);
            if ($group !== null) {
                $groups[] = $group;
            }
        }
        Response::ok(['groups' => $groups]);
    }

    /** One group with members and totals (any signed-in user). */
    public function get(int $id): void
    {
        $this->auth->requireAuth();
        $group = $this->loadGroup($id);
        if ($group === null) {
            Response::notFound('Group not found.');
        }
        Response::ok(['group' => $group]);
    }

    /** Create a group with its members (admin only). */
    public function create(): void
    {
        $this->auth->requireAdmin();
        $data = parseBody();
        $name = trim($data['name'] ?? '');
        $description = trim($data['description'] ?? '');
        $studentIds = $this->parseStudentIds($data['student_ids'] ?? []);

        if ($name === '') {
            Response::badRequest('Group name is required.');
        }
        $this->assertStudentsExist($studentIds);

        $this->pdo->beginTransaction();
        try {
            $stmt = $this->pdo->prepare(
                'INSERT INTO groups (name, description) VALUES (?, ?)'
            );
            $stmt->execute([$name, $description === '' ? null : $description]);
            $groupId = (int)$this->pdo->lastInsertId();
            $this->replaceMembers($groupId, $studentIds);
            $this->pdo->commit();
        } catch (Throwable $e) {
            $this->pdo->rollBack();
            throw $e;
        }

        $group = $this->loadGroup($groupId);
        Response::json(['group' => $group], 201);
    }

    /** Rename / re-describe a group and replace its members (admin only). */
    public function update(int $id): void
    {
        $this->auth->requireAdmin();
        if ($this->loadGroup($id) === null) {
            Response::notFound('Group not found.');
        }
        $data = parseBody();
        $name = trim($data['name'] ?? '');
        $description = trim($data['description'] ?? '');
        $studentIds = $this->parseStudentIds($data['student_ids'] ?? []);

        if ($name === '') {
            Response::badRequest('Group name is required.');
        }
        $this->assertStudentsExist($studentIds);

        $this->pdo->beginTransaction();
        try {
            $stmt = $this->pdo->prepare(
                'UPDATE groups SET name = ?, description = ? WHERE id = ?'
            );
            $stmt->execute([$name, $description === '' ? null : $description, $id]);
            $this->replaceMembers($id, $studentIds);
            $this->pdo->commit();
        } catch (Throwable $e) {
            $this->pdo->rollBack();
            throw $e;
        }

        Response::ok(['group' => $this->loadGroup($id)]);
    }

    /** Delete a group and its memberships (admin only). */
    public function delete(int $id): void
    {
        $this->auth->requireAdmin();
        if ($this->loadGroup($id) === null) {
            Response::notFound('Group not found.');
        }
        $stmt = $this->pdo->prepare('DELETE FROM groups WHERE id = ?');
        $stmt->execute([$id]);
        Response::ok(['deleted' => $stmt->rowCount()]);
    }

    /** One group with members (each with all-time total) and group total. */
    private function loadGroup(int $id): ?array
    {
        $stmt = $this->pdo->prepare(
            'SELECT id, name, description FROM groups WHERE id = ? LIMIT 1'
        );
        $stmt->execute([$id]);
        $row = $stmt->fetch();
        if ($row === false) {
            return null;
        }

        $memberStmt = $this->pdo->prepare(
            'SELECT s.id, s.name, s.roll_no,
                    COALESCE(SUM(i.amount), 0) AS total_paid
             FROM group_members gm
             JOIN students s ON s.id = gm.student_id
             LEFT JOIN incomes i ON i.student_id = s.id
             WHERE gm.group_id = ?
             GROUP BY s.id, s.name, s.roll_no
             ORDER BY s.name ASC'
        );
        $memberStmt->execute([$id]);
        $members = [];
        $total = 0.0;
        foreach ($memberStmt->fetchAll() as $m) {
            $paid = (float)$m['total_paid'];
            $total += $paid;
            $members[] = [
                'id' => (int)$m['id'],
                'name' => $m['name'],
                'roll_no' => $m['roll_no'],
                'total_paid' => $paid,
            ];
        }

        return [
            'id' => (int)$row['id'],
            'name' => $row['name'],
            'description' => $row['description'],
            'member_count' => count($members),
            'total_contributed' => $total,
            'members' => $members,
        ];
    }

    /** Normalise student_ids to a deduplicated list of positive ints. */
    private function parseStudentIds(mixed $value): array
    {
        if (!is_array($value)) {
            return [];
        }
        $ids = [];
        foreach ($value as $raw) {
            $id = (int)$raw;
            if ($id > 0 && !in_array($id, $ids, true)) {
                $ids[] = $id;
            }
        }
        return $ids;
    }

    /** 422 when any requested member id is not a real student. */
    private function assertStudentsExist(array $studentIds): void
    {
        if ($studentIds === []) {
            return;
        }
        $placeholders = implode(',', array_fill(0, count($studentIds), '?'));
        $stmt = $this->pdo->prepare(
            "SELECT COUNT(*) FROM students WHERE id IN ($placeholders)"
        );
        $stmt->execute($studentIds);
        if ((int)$stmt->fetchColumn() !== count($studentIds)) {
            Response::badRequest('One or more selected students do not exist.');
        }
    }

    private function replaceMembers(int $groupId, array $studentIds): void
    {
        $this->pdo->prepare('DELETE FROM group_members WHERE group_id = ?')
            ->execute([$groupId]);
        if ($studentIds === []) {
            return;
        }
        $stmt = $this->pdo->prepare(
            'INSERT INTO group_members (group_id, student_id) VALUES (?, ?)'
        );
        foreach ($studentIds as $studentId) {
            $stmt->execute([$groupId, $studentId]);
        }
    }
}
