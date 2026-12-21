const fs = require("fs");
const path = require("path");

describe("Firestore composite indexes", () => {
  let indexes;

  beforeAll(() => {
    indexes = JSON.parse(
      fs.readFileSync(
        path.resolve(__dirname, "../../firestore.indexes.json"),
        "utf8",
      ),
    );
  });

  function hasIndex(expectedFields, collectionGroup = "attendance_records") {
    return indexes.indexes.some((index) => {
      if (index.collectionGroup !== collectionGroup) return false;
      if (index.queryScope !== "COLLECTION") return false;
      return expectedFields.every(([fieldPath, order], position) => {
        const field = index.fields[position];
        return field?.fieldPath === fieldPath && field?.order === order;
      }) && index.fields.length === expectedFields.length;
    });
  }

  test("supports class and section date-range report query", () => {
    expect(
      hasIndex([
        ["class", "ASCENDING"],
        ["section", "ASCENDING"],
        ["dateKey", "ASCENDING"],
      ]),
    ).toBe(true);
  });

  test("supports class, section and course date-range report query", () => {
    expect(
      hasIndex([
        ["class", "ASCENDING"],
        ["section", "ASCENDING"],
        ["courseId", "ASCENDING"],
        ["dateKey", "ASCENDING"],
      ]),
    ).toBe(true);
  });
  
  test("supports admin announcement list query", () => {
    expect(
      hasIndex([
        ["isActive", "ASCENDING"],
        ["createdAt", "DESCENDING"],
      ], "announcements"),
    ).toBe(true);
  });

  test("supports urgent announcement query", () => {
    expect(
      hasIndex([
        ["isActive", "ASCENDING"],
        ["isUrgent", "ASCENDING"],
        ["createdAt", "DESCENDING"],
      ], "announcements"),
    ).toBe(true);
  });

  test("supports audience-filtered announcement query", () => {
    expect(
      hasIndex([
        ["isActive", "ASCENDING"],
        ["audience", "ASCENDING"],
        ["createdAt", "DESCENDING"],
      ], "announcements"),
    ).toBe(true);
  });
});
