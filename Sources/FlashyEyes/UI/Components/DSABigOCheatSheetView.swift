import SwiftUI

// MARK: - Big-O Complexity & Interview Cheat Sheet Popover View
public struct DSABigOCheatSheetView: View {
    @Binding var isPresented: Bool

    public init(isPresented: Binding<Bool>) {
        self._isPresented = isPresented
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "function")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.blue)
                    Text("Big-O & Constraints Cheat Sheet")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }

                Spacer()

                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }

            Divider().opacity(0.12)

            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 16) {
                    // Section 1: Input Size (N) Rule of Thumb
                    VStack(alignment: .leading, spacing: 8) {
                        Text("1. Input Size (N) ➔ Target Time Complexity")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.primary)

                        Text("Use constraint bounds in LeetCode problem descriptions to instantly identify optimal algorithms:")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)

                        VStack(spacing: 4) {
                            constraintRow(constraint: "N ≤ 10 – 12", complexity: "O(N!)", algorithms: "Permutations, Traveling Salesman")
                            constraintRow(constraint: "N ≤ 20 – 25", complexity: "O(2ⁿ)", algorithms: "Subsets, Backtracking, Meet-in-the-Middle")
                            constraintRow(constraint: "N ≤ 100 – 500", complexity: "O(N³)", algorithms: "Floyd-Warshall, Matrix Multiplication, 3D DP")
                            constraintRow(constraint: "N ≤ 1,000 – 5,000", complexity: "O(N²)", algorithms: "Two Pointers, All Pairs, 2D DP, Nested Loops")
                            constraintRow(constraint: "N ≤ 100,000 – 10⁶", complexity: "O(N log N)", algorithms: "Sorting, Binary Search, Heaps, Segment Trees")
                            constraintRow(constraint: "N ≤ 10⁷ – 10⁸", complexity: "O(N)", algorithms: "Hash Map, Sliding Window, Monotonic Stack, Prefix Sum")
                            constraintRow(constraint: "N ≥ 10⁹", complexity: "O(log N) / O(1)", algorithms: "Binary Search, Math, Bitwise Tricks, Matrix Exponentiation")
                        }
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.03)))

                    // Section 2: Data Structure Operation Complexities
                    VStack(alignment: .leading, spacing: 8) {
                        Text("2. Core Data Structure Operations")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.primary)

                        VStack(spacing: 4) {
                            complexityRow(structure: "Array / Vector", access: "O(1)", search: "O(N)", insert: "O(N)*", delete: "O(N)*")
                            complexityRow(structure: "Linked List", access: "O(N)", search: "O(N)", insert: "O(1)", delete: "O(1)")
                            complexityRow(structure: "Stack / Queue", access: "O(N)", search: "O(N)", insert: "O(1)", delete: "O(1)")
                            complexityRow(structure: "Hash Table / Set", access: "—", search: "O(1)", insert: "O(1)", delete: "O(1)")
                            complexityRow(structure: "Balanced BST (AVL/Red-Black)", access: "—", search: "O(log N)", insert: "O(log N)", delete: "O(log N)")
                            complexityRow(structure: "Heap / Priority Queue", access: "O(1) peek", search: "O(N)", insert: "O(log N)", delete: "O(log N)")
                        }
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.03)))

                    // Section 3: High-Frequency Interview Traps
                    VStack(alignment: .leading, spacing: 6) {
                        Text("3. High-Frequency Interview Edge Cases")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.primary)

                        VStack(alignment: .leading, spacing: 4) {
                            bulletPoint("Array Bounds: empty input `[]`, 1 element `[x]`, all identical `[2, 2, 2]`")
                            bulletPoint("Sign & Overflow: `INT_MIN` negation overflow, negative modulo in circular arrays")
                            bulletPoint("Linked Lists: cycles, even vs odd length middle node, head/tail dummy nodes")
                            bulletPoint("Trees: null root, single node, skewed tree (degenerating into a linked list)")
                            bulletPoint("Graphs: disconnected components, cycles, directed vs undirected graphs")
                        }
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.blue.opacity(0.05)))
                }
            }
        }
        .padding(20)
        .frame(width: 540, height: 480)
        .background(VisualEffectView(material: .hudWindow, blendingMode: .behindWindow))
    }

    private func constraintRow(constraint: String, complexity: String, algorithms: String) -> some View {
        HStack(spacing: 8) {
            Text(constraint)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(width: 110, alignment: .leading)

            Text(complexity)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(.blue)
                .frame(width: 90, alignment: .leading)

            Text(algorithms)
                .font(.system(size: 10))
                .foregroundColor(.primary)
                .lineLimit(1)

            Spacer()
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.02)))
    }

    private func complexityRow(structure: String, access: String, search: String, insert: String, delete: String) -> some View {
        HStack(spacing: 6) {
            Text(structure)
                .font(.system(size: 10, weight: .semibold))
                .frame(width: 140, alignment: .leading)

            Text("Acc: \(access)").font(.system(size: 9, design: .monospaced)).foregroundColor(.secondary).frame(width: 70, alignment: .leading)
            Text("Srch: \(search)").font(.system(size: 9, design: .monospaced)).foregroundColor(.secondary).frame(width: 70, alignment: .leading)
            Text("Ins: \(insert)").font(.system(size: 9, design: .monospaced)).foregroundColor(.secondary).frame(width: 70, alignment: .leading)
            Text("Del: \(delete)").font(.system(size: 9, design: .monospaced)).foregroundColor(.secondary).frame(width: 70, alignment: .leading)
            Spacer()
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.02)))
    }

    private func bulletPoint(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Circle().fill(Color.blue).frame(width: 4, height: 4).padding(.top, 4)
            Text(text).font(.system(size: 10)).foregroundColor(.secondary)
        }
    }
}
