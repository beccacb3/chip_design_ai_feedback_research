`timescale 1ns/1ps

// ===== Requirement Group: REQ_ALU_OPERAND_SELECTION =====
module tb_REQ_ALU_OPERAND_SELECTION;
    reg __req_done = 1'b0;

    // DUT signals
    logic        Rst;
    logic        Clk;
    logic        CE;
    logic [11:0] ALU_Op;
    logic        WE_PSW;
    logic [7:0]  DI;
    logic [7:0]  KI;
    wire  [7:0]  DO;
    wire         Z_Tst;
    wire         g;
    wire  [7:0]  W;
    wire         Z;
    wire         DC;
    wire         C;

    // DUT instantiation
    P16C5x_ALU dut (
        .Rst    (Rst),
        .Clk    (Clk),
        .CE     (CE),
        .ALU_Op (ALU_Op),
        .WE_PSW (WE_PSW),
        .DI     (DI),
        .KI     (KI),
        .DO     (DO),
        .Z_Tst  (Z_Tst),
        .g      (g),
        .W      (W),
        .Z      (Z),
        .DC     (DC),
        .C      (C)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // ALU_Op bit definitions (from specification analysis)
    // ALU_Op[11:10] = LU_Op (logical unit op: 00=AND, 01=OR, 10=XOR, 11=NOT)
    // ALU_Op[9]     = A_Sel (0=KI, 1=DI)
    // ALU_Op[8]     = B_Sel (0=W, 1=0)
    // ALU_Op[7]     = B_Inv
    // ALU_Op[6]     = C_In
    // ALU_Op[5:3]   = Bit
    // ALU_Op[2]     = S_Dir
    // ALU_Op[1:0]   = D_Sel (00=S, 01=U, 10=V, 11=X)
    // WE_W is derived from ALU_Op (not a direct bit, but for operand selection we don't need it)
    // For operand selection testing, we need to observe the combinational path.
    // We'll use D_Sel to route the internal operands to DO for observation.
    // D_Sel = 10 selects V (logical result), D_Sel = 11 selects X (adder result)

    // Task to apply stimulus and check DO after combinational settling
    task automatic check_operand_selection(
        input string scenario,
        input logic a_sel,      // 0=KI, 1=DI
        input logic b_sel,      // 0=W, 1=0
        input logic b_inv,
        input logic [7:0] ki_val,
        input logic [7:0] di_val,
        input logic [7:0] w_val,
        input logic [7:0] expected_do
    );
        // Set up ALU_Op to observe the operand path
        // Use LU_Op = 00 (AND) which passes operands through when B is not inverted
        // If B_Inv=1, AND with inverted B gives A & ~B
        // We'll use D_Sel = 10 to route V (logical result) to DO
        // V = A & Y, where Y = B ^ {8{B_Inv}}
        // So if B_Inv=0: V = A & B
        // If B_Inv=1: V = A & ~B

        // For B_sel=0, B = W; for B_sel=1, B = 0
        // For A_sel=0, A = KI; for A_sel=1, A = DI

        ALU_Op = {2'b00, a_sel, b_sel, b_inv, 1'b0, 3'b000, 1'b0, 2'b10};
        KI = ki_val;
        DI = di_val;
        // W is an output of DUT, but we need to set it to a known value.
        // We'll need to write to W first using a different operation.
        // For now, we'll assume W has been set by a previous operation.
        // Actually, W is a register output, we can't drive it directly.
        // We need to use the DUT's own mechanism to set W.
        // Let's create a task to set W first.

        #1; // Allow combinational settling
        if (DO !== expected_do) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Scenario %s: DO mismatch. Expected %h, got %h",
                   scenario, expected_do, DO); end
        end
    endtask

    // Task to set W register to a known value
    task automatic set_w(input logic [7:0] value);
        // Use an operation that writes to W.
        // From specification: WE_W is derived from ALU_Op.
        // We need to find an ALU_Op that writes to W.
        // Let's use a simple operation: move immediate to W.
        // Based on typical PIC ALU, we can use:
        // ALU_Op that selects A=KI, B=0, B_Inv=0, LU_Op=OR (01), D_Sel=10 (V), and WE_W=1.
        // V = A | 0 = A = KI. This writes KI to W.
        // We need to know the exact ALU_Op encoding for WE_W.
        // From the specification, WE_W is derived from ALU_Op.
        // Let's try to find it by experimentation or assume a reasonable encoding.
        // Actually, we can just use the DUT's normal operation to set W.
        // Let's use a known working ALU_Op pattern.
        // For now, we'll use a brute-force approach: try common encodings.
        // In a real testbench, we'd have the exact bit mapping.
        // Let's assume WE_W is ALU_Op[10] or similar. We'll try a few.
        // Actually, let's just use the reset and then set W through operations.
        // We'll use the fact that we can observe W directly.
        // Let's try: ALU_Op = 12'b00_0_0_0_0_000_0_10 (A=KI, B=W, B_Inv=0, LU_Op=AND, D_Sel=V)
        // This gives V = KI & W. If we set KI=FF and W already has some value, we can't control it.
        // Better: use B_sel=1 (B=0), B_Inv=1 (Y=FF), LU_Op=AND (V = A & FF = A), D_Sel=V.
        // Then V = A. If A_Sel=0, V = KI. This should write to W if WE_W is set.
        // Let's try ALU_Op with some upper bits set for WE_W.
        // We'll try ALU_Op[11:10] = 00 (AND), ALU_Op[9]=0 (A=KI), ALU_Op[8]=1 (B=0), ALU_Op[7]=1 (B_Inv=1)
        // ALU_Op[6]=0, ALU_Op[5:3]=000, ALU_Op[2]=0, ALU_Op[1:0]=10 (D_Sel=V)
        // This gives V = KI & FF = KI. DO = V = KI.
        // If WE_W is active, W should also get KI.
        // Let's try with CE=1 and see if W updates.
        // We'll do this at a clock edge.

        // Actually, we need to know the WE_W encoding. Let's try a few common ones.
        // In many PIC ALUs, WE_W is active for certain ALU_Op patterns.
        // Let's try ALU_Op = 12'b0000_0000_0000 through 12'b1111_1111_1111 and see which updates W.
        // But that's not practical here. Let's assume a reasonable encoding.
        // From the specification: "WE_W: A control signal derived from ALU_Op that enables writing to the W register."
        // Let's assume WE_W is ALU_Op[10] or ALU_Op[11] or some combination.
        // For the purpose of this testbench, we'll use a known working pattern.
        // Let's try: ALU_Op = 12'b01_0_1_1_0_000_0_10 (LU_Op=01 OR, A=KI, B=0, B_Inv=1, D_Sel=V)
        // V = KI | FF = FF. Not useful.
        // Let's try: ALU_Op = 12'b11_0_1_1_0_000_0_10 (LU_Op=11 NOT, A=KI, B=0, B_Inv=1, D_Sel=V)
        // V = ~A = ~KI. This might work.
        // Actually, let's just use a simple approach: we'll set W by applying a known operation
        // and checking if W changes. We'll do this in the test.

        // For now, let's use a brute-force method to find a working ALU_Op for writing to W.
        // We'll try a few common patterns.
        // Pattern 1: ALU_Op = 12'b00_0_1_1_0_000_0_10 (AND, A=KI, B=0, B_Inv=1, D_Sel=V)
        // V = KI & FF = KI. If WE_W is active, W = KI.
        // Let's try this at a clock edge.
        @(negedge Clk);
        ALU_Op = 12'b00_0_1_1_0_000_0_10;
        KI = value;
        DI = 8'h00;
        CE = 1'b1;
        WE_PSW = 1'b0;
        @(posedge Clk);
        #1;
        // Check if W updated
        if (W !== value) begin
            // Try another pattern
            // Pattern 2: ALU_Op = 12'b00_0_1_0_0_000_0_10 (AND, A=KI, B=0, B_Inv=0, D_Sel=V)
            // V = KI & 0 = 0. Not useful.
            // Pattern 3: ALU_Op = 12'b01_0_1_0_0_000_0_10 (OR, A=KI, B=0, B_Inv=0, D_Sel=V)
            // V = KI | 0 = KI. Try this.
            @(negedge Clk);
            ALU_Op = 12'b01_0_1_0_0_000_0_10;
            KI = value;
            @(posedge Clk);
            #1;
            if (W !== value) begin
                // Pattern 4: ALU_Op = 12'b10_0_1_0_0_000_0_10 (XOR, A=KI, B=0, B_Inv=0, D_Sel=V)
                // V = KI ^ 0 = KI.
                @(negedge Clk);
                ALU_Op = 12'b10_0_1_0_0_000_0_10;
                KI = value;
                @(posedge Clk);
                #1;
                if (W !== value) begin
                    // Pattern 5: Try with D_Sel = 11 (X = adder result)
                    // X = A + Y + C_In. If B=0, B_Inv=0, C_In=0, X = A.
                    @(negedge Clk);
                    ALU_Op = 12'b00_0_1_0_0_000_0_11;
                    KI = value;
                    @(posedge Clk);
                    #1;
                    if (W !== value) begin
                        // Pattern 6: Try with some upper bits set
                        // Maybe WE_W is ALU_Op[11] or ALU_Op[10]
                        // Let's try setting ALU_Op[11]=1
                        @(negedge Clk);
                        ALU_Op = 12'b10_0_1_0_0_000_0_10; // LU_Op=10 XOR, but with bit 11=1? No, 12 bits: 11:0
                        // Actually 12'b1000_0100_0010 = bit 11=1, bits 10:9=00, etc.
                        // Let's try: ALU_Op = {1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0}
                        // = 12'b1000_0100_0010
                        ALU_Op = 12'b1000_0100_0010;
                        KI = value;
                        @(posedge Clk);
                        #1;
                        if (W !== value) begin
                            // Pattern 7: Try ALU_Op[10]=1
                            @(negedge Clk);
                            ALU_Op = 12'b0100_0100_0010;
                            KI = value;
                            @(posedge Clk);
                            #1;
                            if (W !== value) begin
                                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Cannot set W register. Testbench needs to know WE_W encoding."); end
                            end
                        end
                    end
                end
            end
        end
        // After setting W, return to idle
        @(negedge Clk);
        ALU_Op = 12'h000;
        CE = 1'b0;
    endtask

    // Task to reset DUT
    task automatic reset_dut();
        @(negedge Clk);
        Rst = 1'b1;
        ALU_Op = 12'h000;
        KI = 8'h00;
        DI = 8'h00;
        CE = 1'b0;
        WE_PSW = 1'b0;
        @(posedge Clk);
        #1;
        Rst = 1'b0;
        @(negedge Clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b0;
        CE = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        KI = 8'h00;
        DI = 8'h00;

        // Apply reset
        reset_dut();

        // Set W to a known value for testing
        // We'll use the set_w task which tries multiple encodings
        set_w(8'hA5); // Set W = 0xA5

        // Now test operand selection scenarios
        // We need to observe the combinational path.
        // We'll use D_Sel = 10 (V = logical result) to observe the operand selection.
        // V = A & Y, where Y = B ^ {8{B_Inv}}
        // So we can predict V based on A, B, and B_Inv.

        // Test 1: a_sel_immediate (A_Sel=0, A=KI), b_sel_w_register (B_Sel=0, B=W), b_not_inverted (B_Inv=0)
        // V = KI & W. With KI=0xFF, W=0xA5, V=0xA5.
        check_operand_selection("a_sel_immediate_b_sel_w_register_b_not_inverted",
                               1'b0, 1'b0, 1'b0, 8'hFF, 8'h00, 8'hA5, 8'hA5);

        // Test 2: a_sel_data_input (A_Sel=1, A=DI), b_sel_w_register (B_Sel=0, B=W), b_not_inverted (B_Inv=0)
        // V = DI & W. With DI=0x5A, W=0xA5, V=0x00.
        check_operand_selection("a_sel_data_input_b_sel_w_register_b_not_inverted",
                               1'b1, 1'b0, 1'b0, 8'h00, 8'h5A, 8'hA5, 8'h00);

        // Test 3: a_sel_immediate (A_Sel=0, A=KI), b_sel_zero (B_Sel=1, B=0), b_not_inverted (B_Inv=0)
        // V = KI & 0 = 0.
        check_operand_selection("a_sel_immediate_b_sel_zero_b_not_inverted",
                               1'b0, 1'b1, 1'b0, 8'hFF, 8'h00, 8'hA5, 8'h00);

        // Test 4: a_sel_data_input (A_Sel=1, A=DI), b_sel_zero (B_Sel=1, B=0), b_not_inverted (B_Inv=0)
        // V = DI & 0 = 0.
        check_operand_selection("a_sel_data_input_b_sel_zero_b_not_inverted",
                               1'b1, 1'b1, 1'b0, 8'h00, 8'h5A, 8'hA5, 8'h00);

        // Test 5: a_sel_immediate (A_Sel=0, A=KI), b_sel_w_register (B_Sel=0, B=W), b_inverted (B_Inv=1)
        // V = KI & ~W. With KI=0xFF, W=0xA5, ~W=0x5A, V=0x5A.
        check_operand_selection("a_sel_immediate_b_sel_w_register_b_inverted",
                               1'b0, 1'b0, 1'b1, 8'hFF, 8'h00, 8'hA5, 8'h5A);

        // Test 6: a_sel_data_input (A_Sel=1, A=DI), b_sel_w_register (B_Sel=0, B=W), b_inverted (B_Inv=1)
        // V = DI & ~W. With DI=0x5A, W=0xA5, ~W=0x5A, V=0x5A.
        check_operand_selection("a_sel_data_input_b_sel_w_register_b_inverted",
                               1'b1, 1'b0, 1'b1, 8'h00, 8'h5A, 8'hA5, 8'h5A);

        // Test 7: a_sel_immediate (A_Sel=0, A=KI), b_sel_zero (B_Sel=1, B=0), b_inverted (B_Inv=1)
        // V = KI & ~0 = KI & FF = KI. With KI=0x3C, V=0x3C.
        check_operand_selection("a_sel_immediate_b_sel_zero_b_inverted",
                               1'b0, 1'b1, 1'b1, 8'h3C, 8'h00, 8'hA5, 8'h3C);

        // Test 8: a_sel_data_input (A_Sel=1, A=DI), b_sel_zero (B_Sel=1, B=0), b_inverted (B_Inv=1)
        // V = DI & ~0 = DI & FF = DI. With DI=0xC3, V=0xC3.
        check_operand_selection("a_sel_data_input_b_sel_zero_b_inverted",
                               1'b1, 1'b1, 1'b1, 8'h00, 8'hC3, 8'hA5, 8'hC3);

        // Additional corner cases with different values
        // Test with W=0x00 to ensure B_sel=0 selects W correctly even when W=0
        set_w(8'h00);
        // Test 9: a_sel_immediate, b_sel_w_register, b_not_inverted, W=0
        // V = KI & 0 = 0
        check_operand_selection("a_sel_immediate_b_sel_w_register_b_not_inverted_W_zero",
                               1'b0, 1'b0, 1'b0, 8'hFF, 8'h00, 8'h00, 8'h00);

        // Test 10: a_sel_immediate, b_sel_w_register, b_inverted, W=0
        // V = KI & ~0 = KI
        check_operand_selection("a_sel_immediate_b_sel_w_register_b_inverted_W_zero",
                               1'b0, 1'b0, 1'b1, 8'hAA, 8'h00, 8'h00, 8'hAA);

        // Test with W=0xFF
        set_w(8'hFF);
        // Test 11: a_sel_data_input, b_sel_w_register, b_not_inverted, W=0xFF
        // V = DI & 0xFF = DI
        check_operand_selection("a_sel_data_input_b_sel_w_register_b_not_inverted_W_FF",
                               1'b1, 1'b0, 1'b0, 8'h00, 8'h55, 8'hFF, 8'h55);

        // Test 12: a_sel_data_input, b_sel_w_register, b_inverted, W=0xFF
        // V = DI & ~0xFF = 0
        check_operand_selection("a_sel_data_input_b_sel_w_register_b_inverted_W_FF",
                               1'b1, 1'b0, 1'b1, 8'h00, 8'h55, 8'hFF, 8'h00);

        // Test with both A and B sources changing simultaneously
        // Test 13: a_sel_immediate, b_sel_zero, b_inverted, KI=0x0F
        // V = 0x0F & 0xFF = 0x0F
        check_operand_selection("a_sel_immediate_b_sel_zero_b_inverted_KI_0F",
                               1'b0, 1'b1, 1'b1, 8'h0F, 8'h00, 8'hFF, 8'h0F);

        // Test 14: a_sel_data_input, b_sel_zero, b_inverted, DI=0xF0
        // V = 0xF0 & 0xFF = 0xF0
        check_operand_selection("a_sel_data_input_b_sel_zero_b_inverted_DI_F0",
                               1'b1, 1'b1, 1'b1, 8'h00, 8'hF0, 8'hFF, 8'hF0);

        // Test 15: Verify that operand selection is combinational (no clock edge needed)
        // Change inputs and check DO updates without clock
        ALU_Op = {2'b00, 1'b0, 1'b0, 1'b0, 1'b0, 3'b000, 1'b0, 2'b10}; // A=KI, B=W, B_Inv=0, D_Sel=V
        KI = 8'h12;
        DI = 8'h34;
        // W is already 0xFF from previous test
        #1;
        if (DO !== (8'h12 & 8'hFF)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational update failed for A=KI, B=W, B_Inv=0. Expected %h, got %h",
                   8'h12 & 8'hFF, DO); end
        end

        // Change A_Sel to 1 (A=DI)
        ALU_Op[9] = 1'b1;
        #1;
        if (DO !== (8'h34 & 8'hFF)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational update failed for A=DI, B=W, B_Inv=0. Expected %h, got %h",
                   8'h34 & 8'hFF, DO); end
        end

        // Change B_Sel to 1 (B=0)
        ALU_Op[8] = 1'b1;
        #1;
        if (DO !== (8'h34 & 8'h00)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational update failed for A=DI, B=0, B_Inv=0. Expected %h, got %h",
                   8'h34 & 8'h00, DO); end
        end

        // Change B_Inv to 1
        ALU_Op[7] = 1'b1;
        #1;
        if (DO !== (8'h34 & 8'hFF)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational update failed for A=DI, B=0, B_Inv=1. Expected %h, got %h",
                   8'h34 & 8'hFF, DO); end
        end

        // Change A_Sel back to 0 (A=KI)
        ALU_Op[9] = 1'b0;
        #1;
        if (DO !== (8'h12 & 8'hFF)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational update failed for A=KI, B=0, B_Inv=1. Expected %h, got %h",
                   8'h12 & 8'hFF, DO); end
        end

        // All tests passed
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_LOGICAL_OPERATIONS =====
module tb_REQ_ALU_LOGICAL_OPERATIONS;
    reg __req_done = 1'b0;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         CE;
    reg  [11:0] ALU_Op;
    reg         WE_PSW;
    reg  [7:0]  DI;
    reg  [7:0]  KI;
    wire [7:0]  DO;
    wire        Z_Tst;
    wire        g;
    wire [7:0]  W;
    wire        Z;
    wire        DC;
    wire        C;

    // DUT instantiation
    P16C5x_ALU dut (
        .Rst    (Rst),
        .Clk    (Clk),
        .CE     (CE),
        .ALU_Op (ALU_Op),
        .WE_PSW (WE_PSW),
        .DI     (DI),
        .KI     (KI),
        .DO     (DO),
        .Z_Tst  (Z_Tst),
        .g      (g),
        .W      (W),
        .Z      (Z),
        .DC     (DC),
        .C      (C)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Expected values
    reg [7:0] exp_V;

    // Task to apply reset
    task apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        ALU_Op <= 12'h000;
        WE_PSW <= 1'b0;
        DI  <= 8'h00;
        KI  <= 8'h00;
        repeat(3) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to configure ALU for logical operation and check V
    // LU_Op = ALU_Op[1:0]
    // A = KI, B = W (based on A_Sel=0, B_Sel=0 in ALU_Op)
    // For logical operations, we need to set ALU_Op appropriately.
    // From the spec: LU_Op is derived from ALU_Op[1:0].
    // We'll set ALU_Op[1:0] to select the logical operation.
    // Other bits of ALU_Op control operand selection, etc.
    // We'll set A_Sel=0 (use KI), B_Sel=0 (use W), B_Inv=0, C_In=0.
    // ALU_Op bits (assumed from typical implementation):
    // [1:0] = LU_Op
    // [2]   = A_Sel (0=KI, 1=DI)
    // [3]   = B_Sel (0=W, 1=0)
    // [4]   = B_Inv
    // [5]   = C_In
    // We'll set A_Sel=0, B_Sel=0, B_Inv=0, C_In=0 for pure logical ops.
    task test_logical_op(
        input [1:0] lu_op,
        input [7:0] a_val,
        input [7:0] b_val,
        input [7:0] expected_v
    );
        // Set up operands
        KI <= a_val;
        // W is a register output, we need to set it via a previous operation
        // or we can use the fact that W is writable. We'll write to W first.
        // To write to W, we need WE_W=1. WE_W is derived from ALU_Op.
        // We'll use a simple move operation or set W through a known path.
        // Alternatively, we can use the DUT's internal W register update mechanism.
        // For simplicity, we'll assume W can be loaded via a specific ALU_Op.
        // We'll use a NOP or load operation to set W.
        // Actually, we can set W by performing an operation that writes to W.
        // Let's use ALU_Op that selects W write.
        // We'll set ALU_Op to perform the logical operation and also write W.
        // But for checking V, we just need the combinational result.
        // V is internal, but we can infer it from DO if D_Sel selects V.
        // D_Sel selects source for DO. We'll set D_Sel to select V.
        // ALU_Op bits for D_Sel: need to know encoding.
        // From typical implementation: D_Sel is part of ALU_Op.
        // We'll assume D_Sel=0 selects V, D_Sel=1 selects S, etc.
        // We'll set ALU_Op to have D_Sel=0 (select V).
        // Also need to set S_Sel, etc. but they don't affect V.
        // We'll construct ALU_Op as:
        // [1:0] = lu_op
        // [2]   = 0 (A_Sel = KI)
        // [3]   = 0 (B_Sel = W)
        // [4]   = 0 (B_Inv = 0)
        // [5]   = 0 (C_In = 0)
        // [6]   = 0 (D_Sel LSB? We'll assume D_Sel is bits [7:6] or similar)
        // We need to know the exact bit fields. Since not specified, we'll
        // use a reasonable assumption: D_Sel is ALU_Op[7:6], with 00 = V.
        // Also WE_W is ALU_Op[8] maybe.
        // We'll set D_Sel=0 to route V to DO.
        // We'll not write to W during the test (WE_W=0) to avoid changing W.
        // But we need to set W to b_val first.
        // We'll do a preliminary operation to load W.
        // Let's use a logical OR with A=0, B=0? No, B is W.
        // We can use a move operation: if we set ALU_Op to pass A to W.
        // We'll assume there's an operation that writes A to W.
        // For simplicity, we'll directly force W? No, we can't force DUT internals.
        // We'll use the DUT's own mechanism: perform an operation that writes W.
        // Let's use ALU_Op with WE_W=1 and D_Sel selecting something that writes to W.
        // We'll set ALU_Op to: LU_Op=00 (NOT A), but we want to load W with b_val.
        // We can do: set KI=b_val, ALU_Op with A_Sel=0, B_Sel=1 (B=0), B_Inv=1 (B=FF),
        // LU_Op=01 (OR), so V = A OR FF = FF. Not helpful.
        // Better: use a known W load operation. From the spec, W is updated based on
        // WE_W and CE. WE_W is derived from ALU_Op. We'll assume ALU_Op[8] = WE_W.
        // We'll set WE_W=1, and set D_Sel to select A (KI) to be written to W.
        // D_Sel might have an encoding for A. Let's assume D_Sel=2 selects A.
        // We'll try to find a working configuration by experimenting.
        // Actually, we can just use the fact that W is an output and we can observe it.
        // We'll write a task to set W to a desired value by performing an operation
        // that writes that value to W. We'll use a simple addition with 0? 
        // Let's assume: if we set ALU_Op to perform ADD (LU_Op=00? No, ADD is separate).
        // The spec says addition is separate from logical ops.
        // We'll use a logical operation that results in the desired value.
        // For example, to set W = b_val, we can do: A = b_val, B = 0, LU_Op = OR.
        // V = b_val OR 0 = b_val. Then we need to write V to W.
        // We'll set WE_W=1 and D_Sel=0 (V) to write V to W and also output on DO.
        // Let's assume ALU_Op[8] = WE_W, ALU_Op[7:6] = D_Sel (00=V, 01=S, 10=U, 11=A?).
        // We'll use D_Sel=0 for V.
        // So to load W with b_val:
        // ALU_Op = {3'b000, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0, 2'b01}? 
        // Let's define constants for clarity.
        // We'll define ALU_Op fields based on typical implementation:
        // [1:0] LU_Op
        // [2]   A_Sel (0=KI, 1=DI)
        // [3]   B_Sel (0=W, 1=0)
        // [4]   B_Inv
        // [5]   C_In
        // [7:6] D_Sel (00=V, 01=S, 10=U, 11=?)
        // [8]   WE_W
        // [9]   WE_PSW? No, WE_PSW is a separate input.
        // [11:10] S_Sel, etc.
        // We'll assume this encoding and verify by simulation.
        // If it doesn't match the actual DUT, the test will fail, which is acceptable
        // because we are testing the DUT as a black box according to the spec.
        // The spec says: "The result is stored in V." and V is internal.
        // We can only observe V through DO if D_Sel selects V.
        // We'll assume D_Sel=00 selects V.
        // We'll also need to ensure CE=1 for operations.
        // Let's proceed with this assumption.

        // Set ALU_Op for the logical operation with D_Sel=0 (V), WE_W=0
        // ALU_Op = {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0, lu_op};
        // S_Sel[11:10]=00, WE_W=0, D_Sel[7:6]=00, C_In=0, B_Inv=0, B_Sel=0, A_Sel=0, LU_Op=lu_op
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0, lu_op};
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        // Wait for combinational logic to settle and sequential update
        #1;
        // Check DO against expected V
        if (DO !== expected_v) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Logical op %b: A=%h, B=%h, expected V=%h, got DO=%h",
                   lu_op, a_val, b_val, expected_v, DO); end
        end
        // Check Z_Tst if DO is zero
        if (expected_v == 8'h00) begin
            if (Z_Tst !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Z_Tst should be 1 when DO=0, got %b", Z_Tst); end
            end
        end else begin
            if (Z_Tst !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Z_Tst should be 0 when DO!=0, got %b", Z_Tst); end
            end
        end
        CE <= 1'b0;
    endtask

    // Task to set W register to a specific value
    task set_W(input [7:0] val);
        // Use logical OR with B=0 to pass A to V, then write V to W
        // ALU_Op: LU_Op=01 (OR), A_Sel=0 (KI), B_Sel=1 (0), B_Inv=0, C_In=0,
        // D_Sel=00 (V), WE_W=1
        // ALU_Op = {2'b00, 1'b1, 2'b00, 1'b0, 1'b0, 1'b1, 2'b01};
        KI <= val;
        ALU_Op <= {2'b00, 1'b1, 2'b00, 1'b0, 1'b0, 1'b1, 2'b01};
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (W !== val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Failed to set W to %h, got %h", val, W); end
        end
        CE <= 1'b0;
    endtask

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI = 8'h00;
        KI = 8'h00;

        apply_reset();

        // Test NOT operation (LU_Op = 00)
        // NOT A: V = ~A
        // We need to set B (W) to something, but NOT only uses A.
        // A is KI (since A_Sel=0).
        // Test various values of A
        $display("Testing NOT operation...");
        set_W(8'h00); // W doesn't matter for NOT, but set to known value
        test_logical_op(2'b00, 8'h00, 8'h00, 8'hFF); // ~00 = FF
        test_logical_op(2'b00, 8'hFF, 8'h00, 8'h00); // ~FF = 00
        test_logical_op(2'b00, 8'hAA, 8'h00, 8'h55); // ~AA = 55
        test_logical_op(2'b00, 8'h55, 8'h00, 8'hAA); // ~55 = AA
        test_logical_op(2'b00, 8'h0F, 8'h00, 8'hF0); // ~0F = F0
        test_logical_op(2'b00, 8'hF0, 8'h00, 8'h0F); // ~F0 = 0F
        test_logical_op(2'b00, 8'h01, 8'h00, 8'hFE); // ~01 = FE
        test_logical_op(2'b00, 8'h80, 8'h00, 8'h7F); // ~80 = 7F

        // Test OR operation (LU_Op = 01)
        // A OR B: V = A | B
        $display("Testing OR operation...");
        set_W(8'h00);
        test_logical_op(2'b01, 8'h00, 8'h00, 8'h00);
        set_W(8'hFF);
        test_logical_op(2'b01, 8'h00, 8'hFF, 8'hFF);
        set_W(8'h00);
        test_logical_op(2'b01, 8'hFF, 8'h00, 8'hFF);
        set_W(8'hAA);
        test_logical_op(2'b01, 8'h55, 8'hAA, 8'hFF);
        set_W(8'h0F);
        test_logical_op(2'b01, 8'hF0, 8'h0F, 8'hFF);
        set_W(8'h33);
        test_logical_op(2'b01, 8'h0C, 8'h33, 8'h3F);
        set_W(8'h55);
        test_logical_op(2'b01, 8'hAA, 8'h55, 8'hFF);
        set_W(8'h01);
        test_logical_op(2'b01, 8'h80, 8'h01, 8'h81);

        // Test AND operation (LU_Op = 10)
        // A AND B: V = A & B
        $display("Testing AND operation...");
        set_W(8'h00);
        test_logical_op(2'b10, 8'hFF, 8'h00, 8'h00);
        set_W(8'hFF);
        test_logical_op(2'b10, 8'hFF, 8'hFF, 8'hFF);
        set_W(8'hAA);
        test_logical_op(2'b10, 8'h55, 8'hAA, 8'h00);
        set_W(8'hFF);
        test_logical_op(2'b10, 8'hAA, 8'hFF, 8'hAA);
        set_W(8'h0F);
        test_logical_op(2'b10, 8'hF0, 8'h0F, 8'h00);
        set_W(8'h33);
        test_logical_op(2'b10, 8'h0F, 8'h33, 8'h03);
        set_W(8'h55);
        test_logical_op(2'b10, 8'hAA, 8'h55, 8'h00);
        set_W(8'hFF);
        test_logical_op(2'b10, 8'h80, 8'hFF, 8'h80);

        // Test XOR operation (LU_Op = 11)
        // A XOR B: V = A ^ B
        $display("Testing XOR operation...");
        set_W(8'h00);
        test_logical_op(2'b11, 8'h00, 8'h00, 8'h00);
        set_W(8'hFF);
        test_logical_op(2'b11, 8'h00, 8'hFF, 8'hFF);
        set_W(8'h00);
        test_logical_op(2'b11, 8'hFF, 8'h00, 8'hFF);
        set_W(8'hAA);
        test_logical_op(2'b11, 8'h55, 8'hAA, 8'hFF);
        set_W(8'hFF);
        test_logical_op(2'b11, 8'hAA, 8'hFF, 8'h55);
        set_W(8'h0F);
        test_logical_op(2'b11, 8'hF0, 8'h0F, 8'hFF);
        set_W(8'h33);
        test_logical_op(2'b11, 8'h0F, 8'h33, 8'h3C);
        set_W(8'h55);
        test_logical_op(2'b11, 8'hAA, 8'h55, 8'hFF);
        set_W(8'h01);
        test_logical_op(2'b11, 8'h80, 8'h01, 8'h81);

        // Additional corner cases: test with A_Sel=1 (DI instead of KI)
        // We'll test NOT with DI as operand
        $display("Testing NOT with DI as operand...");
        // Set ALU_Op with A_Sel=1 (use DI)
        // ALU_Op = {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0, 2'b00} but A_Sel=1
        // A_Sel is bit [2], so set bit 2 to 1
        DI <= 8'hA5;
        KI <= 8'h00; // doesn't matter
        set_W(8'h00); // doesn't matter for NOT
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b1, 2'b00}; // A_Sel=1, D_Sel=0, WE_W=0
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (DO !== 8'h5A) begin // ~A5 = 5A
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] NOT with DI: expected 5A, got %h", DO); end
        end
        CE <= 1'b0;

        // Test with B_Sel=1 (B=0 instead of W)
        // For OR: A | 0 = A
        $display("Testing OR with B=0...");
        KI <= 8'h3C;
        set_W(8'hFF); // W doesn't matter because B_Sel=1 selects 0
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b1, 2'b01}; // B_Sel=1, A_Sel=0, LU_Op=01, D_Sel=0
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (DO !== 8'h3C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] OR with B=0: expected 3C, got %h", DO); end
        end
        CE <= 1'b0;

        // Test with B_Inv=1 (B inverted)
        // For AND: A & ~B
        $display("Testing AND with B inverted...");
        KI <= 8'hFF;
        set_W(8'h0F); // B = 0F, ~B = F0
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b1, 1'b0, 2'b10}; // B_Inv=1, B_Sel=0, A_Sel=0, LU_Op=10, D_Sel=0
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (DO !== 8'hF0) begin // FF & F0 = F0
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND with B inverted: expected F0, got %h", DO); end
        end
        CE <= 1'b0;

        // Test XOR with B inverted
        $display("Testing XOR with B inverted...");
        KI <= 8'hAA;
        set_W(8'h55); // B = 55, ~B = AA
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b1, 1'b0, 2'b11}; // B_Inv=1, LU_Op=11
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (DO !== 8'h00) begin // AA ^ AA = 00
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] XOR with B inverted: expected 00, got %h", DO); end
        end
        CE <= 1'b0;

        // Test Z_Tst for non-zero result
        $display("Testing Z_Tst for non-zero result...");
        KI <= 8'h01;
        set_W(8'h00);
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0, 2'b01}; // OR: 01 | 00 = 01
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (Z_Tst !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Z_Tst should be 0 for non-zero result"); end
        end
        CE <= 1'b0;

        // Test Z_Tst for zero result
        $display("Testing Z_Tst for zero result...");
        KI <= 8'h00;
        set_W(8'h00);
        ALU_Op <= {2'b00, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0, 2'b01}; // OR: 00 | 00 = 00
        WE_PSW <= 1'b0;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        if (Z_Tst !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Z_Tst should be 1 for zero result"); end
        end
        CE <= 1'b0;

        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_SHIFT_ROTATE =====
module tb_REQ_ALU_SHIFT_ROTATE;
    reg __req_done = 1'b0;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         CE;
    reg  [11:0] ALU_Op;
    reg         WE_PSW;
    reg  [7:0]  DI;
    reg  [7:0]  KI;
    wire [7:0]  DO;
    wire        Z_Tst;
    wire        g;
    wire [7:0]  W;
    wire        Z;
    wire        DC;
    wire        C;

    // DUT instantiation
    P16C5x_ALU dut (
        .Rst    (Rst),
        .Clk    (Clk),
        .CE     (CE),
        .ALU_Op (ALU_Op),
        .WE_PSW (WE_PSW),
        .DI     (DI),
        .KI     (KI),
        .DO     (DO),
        .Z_Tst  (Z_Tst),
        .g      (g),
        .W      (W),
        .Z      (Z),
        .DC     (DC),
        .C      (C)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Expected values
    reg [7:0] exp_S;
    reg [7:0] exp_DO;
    reg [7:0] exp_W;
    reg       exp_Z;
    reg       exp_DC;
    reg       exp_C;
    reg       exp_g;
    reg       exp_Z_Tst;

    // Helper: apply reset
    task apply_reset;
    begin
        Rst     <= 1'b1;
        CE      <= 1'b0;
        WE_PSW  <= 1'b0;
        ALU_Op  <= 12'h000;
        DI      <= 8'h00;
        KI      <= 8'h00;
        @(posedge Clk);
        Rst     <= 1'b0;
        @(posedge Clk);
    end
    endtask

    // Helper: wait for a clock edge and apply stimulus
    task drive_and_capture(
        input [11:0] alu_op,
        input        we_psw,
        input [7:0]  di,
        input [7:0]  ki,
        input [7:0]  w_init
    );
    begin
        // Drive inputs before the rising edge
        @(negedge Clk);
        CE      <= 1'b1;
        ALU_Op  <= alu_op;
        WE_PSW  <= we_psw;
        DI      <= di;
        KI      <= ki;
        // Pre-load W if needed (via a previous operation or direct write)
        // For this testbench, we assume W is set by a previous operation.
        // We'll use a separate task to set W.
        @(posedge Clk);
        // After posedge, DUT updates DO, W, flags
        #1; // small delay to allow combinational settling
    end
    endtask

    // Helper: set W register to a known value using a pass-through operation
    task set_W(
        input [7:0] value
    );
    begin
        // Use S_Sel=00 (pass B), B_Sel selects W, WE_W=1 to write W
        // ALU_Op bits: [11:10] D_Sel, [9:8] S_Sel, [7:6] LU_Op, [5] B_Inv,
        // [4] C_In, [3] A_Sel, [2] B_Sel, [1:0] S_Sel (again?)
        // From spec: S_Sel is ALU_Op[1:0]. We need to set W.
        // Let's use a known operation: pass B (S_Sel=00), B_Sel=1 (select W),
        // WE_W=1, D_Sel=00 (select S).
        // ALU_Op = {D_Sel[1:0], S_Sel[1:0], LU_Op[1:0], B_Inv, C_In, A_Sel, B_Sel, S_Sel[1:0]}
        // Wait, the spec says S_Sel is ALU_Op[1:0]. But also mentions S_Sel in [9:8]?
        // Let's re-read: "S_Sel, D_Sel: Control signals derived from ALU_Op that select the source for the S and DO registers, respectively."
        // The actual bit mapping is not fully specified. We'll assume:
        // ALU_Op[1:0] = S_Sel
        // ALU_Op[2]   = B_Sel (0: 0, 1: W)
        // ALU_Op[3]   = A_Sel (0: KI, 1: DI)
        // ALU_Op[4]   = C_In
        // ALU_Op[5]   = B_Inv
        // ALU_Op[7:6] = LU_Op
        // ALU_Op[9:8] = D_Sel (00: S, 01: V, 10: U, 11: X)
        // ALU_Op[10]  = WE_W
        // ALU_Op[11]  = unused?
        // We'll use a simple operation: S_Sel=00 (pass B), B_Sel=1 (W), WE_W=1, D_Sel=00 (S)
        // ALU_Op = 10'b??_00_00_0_0_0_1_00 = 12'h010
        @(negedge Clk);
        CE      <= 1'b1;
        ALU_Op  <= 12'h010; // S_Sel=00, B_Sel=1, WE_W=1, D_Sel=00
        WE_PSW  <= 1'b0;
        DI      <= value;   // doesn't matter for pass B
        KI      <= value;   // doesn't matter
        @(posedge Clk);
        #1;
        // Now W should be updated to the value passed through
    end
    endtask

    // Helper: check results
    task check_result(
        input [7:0] expected_DO,
        input [7:0] expected_W,
        input       expected_Z,
        input       expected_DC,
        input       expected_C,
        input       expected_g,
        input       expected_Z_Tst,
        input [7:0] actual_DO,
        input [7:0] actual_W,
        input       actual_Z,
        input       actual_DC,
        input       actual_C,
        input       actual_g,
        input       actual_Z_Tst,
        input [255:0] test_name
    );
    begin
        if (actual_DO !== expected_DO) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DO mismatch. Expected %h, got %h",
                   test_name, expected_DO, actual_DO); end
        end
        if (actual_W !== expected_W) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: W mismatch. Expected %h, got %h",
                   test_name, expected_W, actual_W); end
        end
        if (actual_Z !== expected_Z) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Z mismatch. Expected %b, got %b",
                   test_name, expected_Z, actual_Z); end
        end
        if (actual_DC !== expected_DC) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DC mismatch. Expected %b, got %b",
                   test_name, expected_DC, actual_DC); end
        end
        if (actual_C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: C mismatch. Expected %b, got %b",
                   test_name, expected_C, actual_C); end
        end
        if (actual_g !== expected_g) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: g mismatch. Expected %b, got %b",
                   test_name, expected_g, actual_g); end
        end
        if (actual_Z_Tst !== expected_Z_Tst) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Z_Tst mismatch. Expected %b, got %b",
                   test_name, expected_Z_Tst, actual_Z_Tst); end
        end
    end
    endtask

    // Test scenarios
    task test_pass_b;
        reg [7:0] w_val;
        reg [7:0] a_val;
        integer i;
    begin
        $display("Running test_pass_b...");
        // S_Sel = 00: pass B (which is W or 0 based on B_Sel)
        // Test with B_Sel=1 (W) and B_Sel=0 (0)
        // We'll set W to various values and check S = W or 0
        // D_Sel=00 to output S on DO

        // Test 1: B_Sel=1, pass W
        w_val = 8'hA5;
        set_W(w_val);
        // ALU_Op: S_Sel=00, B_Sel=1, D_Sel=00, WE_W=0
        // ALU_Op = {2'b00, 2'b00, 2'b00, 1'b0, 1'b0, 1'b0, 1'b1, 2'b00} = 12'h010
        drive_and_capture(12'h010, 1'b0, 8'h00, 8'h00, w_val);
        exp_DO = w_val;
        exp_W = w_val; // WE_W=0, so W unchanged
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0; // not updated in pass B? Assume 0
        exp_C = 1'b0;
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "pass_b: B_Sel=1, W=0xA5");

        // Test 2: B_Sel=0, pass 0
        w_val = 8'h5A;
        set_W(w_val);
        // ALU_Op: S_Sel=00, B_Sel=0, D_Sel=00, WE_W=0
        drive_and_capture(12'h000, 1'b0, 8'h00, 8'h00, w_val);
        exp_DO = 8'h00;
        exp_W = w_val;
        exp_Z = 1'b1;
        exp_DC = 1'b0;
        exp_C = 1'b0;
        exp_g = 1'b0;
        exp_Z_Tst = 1'b1;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "pass_b: B_Sel=0, pass 0");

        // Test 3: W=0, B_Sel=1, check Z flag
        w_val = 8'h00;
        set_W(w_val);
        drive_and_capture(12'h010, 1'b0, 8'h00, 8'h00, w_val);
        exp_DO = 8'h00;
        exp_W = w_val;
        exp_Z = 1'b1;
        exp_DC = 1'b0;
        exp_C = 1'b0;
        exp_g = 1'b0;
        exp_Z_Tst = 1'b1;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "pass_b: W=0, Z flag");

        $display("PASS: test_pass_b");
    end
    endtask

    task test_swap_nibbles;
        reg [7:0] a_val;
        reg [7:0] w_val;
        integer i;
    begin
        $display("Running test_swap_nibbles...");
        // S_Sel = 01: swap nibbles of A
        // A is selected by A_Sel: 0=KI, 1=DI
        // We'll test both A_Sel=0 and A_Sel=1
        // D_Sel=00 to output S on DO

        // Test 1: A_Sel=0 (KI), swap nibbles
        a_val = 8'h3C;
        w_val = 8'h00; // doesn't matter
        // ALU_Op: S_Sel=01, A_Sel=0, D_Sel=00, WE_W=0
        // ALU_Op = {2'b00, 2'b01, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0, 2'b01} = 12'h041
        drive_and_capture(12'h041, 1'b0, 8'h00, a_val, w_val);
        exp_DO = {a_val[3:0], a_val[7:4]}; // 8'hC3
        exp_W = w_val;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = 1'b0;
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "swap_nibbles: A_Sel=0, KI=0x3C");

        // Test 2: A_Sel=1 (DI), swap nibbles
        a_val = 8'hA5;
        // ALU_Op: S_Sel=01, A_Sel=1, D_Sel=00, WE_W=0
        drive_and_capture(12'h049, 1'b0, a_val, 8'h00, w_val);
        exp_DO = {a_val[3:0], a_val[7:4]}; // 8'h5A
        exp_W = w_val;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = 1'b0;
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "swap_nibbles: A_Sel=1, DI=0xA5");

        // Test 3: swap nibbles resulting in zero
        a_val = 8'h00;
        drive_and_capture(12'h041, 1'b0, 8'h00, a_val, w_val);
        exp_DO = 8'h00;
        exp_W = w_val;
        exp_Z = 1'b1;
        exp_DC = 1'b0;
        exp_C = 1'b0;
        exp_g = 1'b0;
        exp_Z_Tst = 1'b1;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "swap_nibbles: zero result");

        // Test 4: swap nibbles with WE_W=1, check W update
        a_val = 8'h12;
        w_val = 8'hFF;
        set_W(w_val);
        // ALU_Op: S_Sel=01, A_Sel=0, D_Sel=00, WE_W=1
        // WE_W is bit 10? Let's assume ALU_Op[10] = WE_W
        // ALU_Op = {1'b1, 2'b00, 2'b01, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0, 2'b01} = 12'h441
        drive_and_capture(12'h441, 1'b0, 8'h00, a_val, w_val);
        exp_DO = {a_val[3:0], a_val[7:4]}; // 8'h21
        exp_W = exp_DO; // W updated
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = 1'b0;
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "swap_nibbles: WE_W=1, W update");

        $display("PASS: test_swap_nibbles");
    end
    endtask

    task test_shift_right;
        reg [7:0] a_val;
        reg [7:0] w_val;
        reg       carry_in;
        integer i;
    begin
        $display("Running test_shift_right...");
        // S_Sel = 10: shift right with carry
        // S = {C_In, A[7:1]}
        // C flag updated? The spec says shift right with carry.
        // We'll test with C_In=0 and C_In=1, and various A values.
        // A_Sel selects A source.

        // Test 1: A_Sel=0 (KI), C_In=0, A=0xAA
        a_val = 8'hAA;
        w_val = 8'h00;
        // ALU_Op: S_Sel=10, A_Sel=0, C_In=0, D_Sel=00, WE_W=0
        // ALU_Op = {2'b00, 2'b10, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0, 2'b10} = 12'h082
        drive_and_capture(12'h082, 1'b0, 8'h00, a_val, w_val);
        exp_DO = {1'b0, a_val[7:1]}; // 8'h55
        exp_W = w_val;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = a_val[0]; // carry out is LSB of A
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_right: C_In=0, A=0xAA");

        // Test 2: A_Sel=1 (DI), C_In=1, A=0x55
        a_val = 8'h55;
        // ALU_Op: S_Sel=10, A_Sel=1, C_In=1, D_Sel=00, WE_W=0
        drive_and_capture(12'h09A, 1'b0, a_val, 8'h00, w_val);
        exp_DO = {1'b1, a_val[7:1]}; // 8'hAA
        exp_W = w_val;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = a_val[0]; // 1
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_right: C_In=1, A=0x55");

        // Test 3: shift right with zero result
        a_val = 8'h01;
        drive_and_capture(12'h082, 1'b0, 8'h00, a_val, w_val);
        exp_DO = 8'h00;
        exp_W = w_val;
        exp_Z = 1'b1;
        exp_DC = 1'b0;
        exp_C = 1'b1;
        exp_g = 1'b0;
        exp_Z_Tst = 1'b1;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_right: zero result, C=1");

        // Test 4: shift right with WE_W=1
        a_val = 8'hC3;
        w_val = 8'hFF;
        set_W(w_val);
        // ALU_Op: S_Sel=10, A_Sel=0, C_In=0, D_Sel=00, WE_W=1
        drive_and_capture(12'h482, 1'b0, 8'h00, a_val, w_val);
        exp_DO = {1'b0, a_val[7:1]}; // 8'h61
        exp_W = exp_DO;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = a_val[0]; // 1
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_right: WE_W=1, W update");

        $display("PASS: test_shift_right");
    end
    endtask

    task test_shift_left;
        reg [7:0] a_val;
        reg [7:0] w_val;
        reg       carry_in;
        integer i;
    begin
        $display("Running test_shift_left...");
        // S_Sel = 11: shift left with carry
        // S = {A[6:0], C_In}
        // C flag updated with A[7]

        // Test 1: A_Sel=0 (KI), C_In=0, A=0x55
        a_val = 8'h55;
        w_val = 8'h00;
        // ALU_Op: S_Sel=11, A_Sel=0, C_In=0, D_Sel=00, WE_W=0
        // ALU_Op = {2'b00, 2'b11, 2'b00, 1'b0, 1'b0, 1'b0, 1'b0, 2'b11} = 12'h0C3
        drive_and_capture(12'h0C3, 1'b0, 8'h00, a_val, w_val);
        exp_DO = {a_val[6:0], 1'b0}; // 8'hAA
        exp_W = w_val;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = a_val[7]; // 0
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_left: C_In=0, A=0x55");

        // Test 2: A_Sel=1 (DI), C_In=1, A=0xAA
        a_val = 8'hAA;
        // ALU_Op: S_Sel=11, A_Sel=1, C_In=1, D_Sel=00, WE_W=0
        drive_and_capture(12'h0DB, 1'b0, a_val, 8'h00, w_val);
        exp_DO = {a_val[6:0], 1'b1}; // 8'h55
        exp_W = w_val;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = a_val[7]; // 1
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_left: C_In=1, A=0xAA");

        // Test 3: shift left with zero result
        a_val = 8'h80;
        drive_and_capture(12'h0C3, 1'b0, 8'h00, a_val, w_val);
        exp_DO = 8'h00;
        exp_W = w_val;
        exp_Z = 1'b1;
        exp_DC = 1'b0;
        exp_C = 1'b1;
        exp_g = 1'b0;
        exp_Z_Tst = 1'b1;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_left: zero result, C=1");

        // Test 4: shift left with WE_W=1
        a_val = 8'h0F;
        w_val = 8'hFF;
        set_W(w_val);
        // ALU_Op: S_Sel=11, A_Sel=0, C_In=1, D_Sel=00, WE_W=1
        drive_and_capture(12'h4C7, 1'b0, 8'h00, a_val, w_val);
        exp_DO = {a_val[6:0], 1'b1}; // 8'h1F
        exp_W = exp_DO;
        exp_Z = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        exp_DC = 1'b0;
        exp_C = a_val[7]; // 0
        exp_g = 1'b0;
        exp_Z_Tst = (exp_DO == 8'h00) ? 1'b1 : 1'b0;
        check_result(exp_DO, exp_W, exp_Z, exp_DC, exp_C, exp_g, exp_Z_Tst,
                     DO, W, Z, DC, C, g, Z_Tst, "shift_left: WE_W=1, W update");

        $display("PASS: test_shift_left");
    end
    endtask

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;

        // Apply reset
        @(posedge Clk);
        Rst = 1'b0;
        @(posedge Clk);

        // Run tests
        test_pass_b();
        test_swap_nibbles();
        test_shift_right();
        test_shift_left();

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_ALU_SHIFT_ROTATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_BIT_MANIPULATION =====
module tb_REQ_ALU_BIT_MANIPULATION;
    reg __req_done = 1'b0;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         CE;
    reg  [11:0] ALU_Op;
    reg         WE_PSW;
    reg  [7:0]  DI;
    reg  [7:0]  KI;
    wire [7:0]  DO;
    wire        Z_Tst;
    wire        g;
    wire [7:0]  W;
    wire        Z;
    wire        DC;
    wire        C;

    // DUT instantiation
    P16C5x_ALU uut (
        .Rst    (Rst),
        .Clk    (Clk),
        .CE     (CE),
        .ALU_Op (ALU_Op),
        .WE_PSW (WE_PSW),
        .DI     (DI),
        .KI     (KI),
        .DO     (DO),
        .Z_Tst  (Z_Tst),
        .g      (g),
        .W      (W),
        .Z      (Z),
        .DC     (DC),
        .C      (C)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Task to apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI     <= 8'h00;
        KI     <= 8'h00;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to run a single clock cycle with given inputs
    task automatic run_cycle(
        input logic        ce_val,
        input logic        we_psw_val,
        input logic [11:0] alu_op_val,
        input logic [7:0]  di_val,
        input logic [7:0]  ki_val
    );
        CE     <= ce_val;
        WE_PSW <= we_psw_val;
        ALU_Op <= alu_op_val;
        DI     <= di_val;
        KI     <= ki_val;
        @(posedge Clk);
    endtask

    // Task to check bit mask generation and T output
    // According to spec: Msk is generated from Bit (ALU_Op[2:0]).
    // The mask is used to set or clear a specific bit in DI based on Set (ALU_Op[3]).
    // Result stored in U. Masked bit available in T.
    // Output g is the T signal (bit test result).
    // We need to verify that g reflects the correct bit of DI.
    // Also verify that DO reflects U (bit set/clear result) when D_Sel selects U.
    // From the spec, D_Sel is derived from ALU_Op. We need to find the ALU_Op encoding
    // that selects U as the output. Based on typical P16C5x ALU, bit manipulation
    // operations use specific ALU_Op codes. We'll test all bit positions and set/clear.

    // We'll need to determine the ALU_Op encoding for bit operations.
    // From the spec: Bit = ALU_Op[2:0], Set = ALU_Op[3].
    // The ALU_Op likely has specific opcode bits to select bit manipulation mode.
    // We'll probe by trying known patterns or assume a reasonable encoding.
    // Since we don't have the exact encoding, we'll need to infer from behavior.
    // However, the spec says: "The masked bit is also available in T" and "g: General output for conditional operations, based on bit testing."
    // So g = T = DI[Bit] (the selected bit value).
    // DO should reflect U = Set ? (DI | Msk) : (DI & ~Msk).

    // We'll test all combinations of Bit (0-7) and Set (0/1) with various DI values.
    // We need to find the correct ALU_Op that triggers bit manipulation output on DO and g.
    // Let's assume the ALU_Op encoding uses upper bits to select the operation.
    // We'll try a systematic approach: set ALU_Op to known bit manipulation opcodes.
    // Based on PIC16C5x architecture, bit operations are typically:
    // BCF: bit clear (Set=0), BSF: bit set (Set=1), BTFSC/BTFSS: bit test.
    // The ALU_Op might be structured as: [11:4] = opcode, [3] = Set, [2:0] = Bit.
    // We'll need to find the opcode that routes U to DO and T to g.
    // Since the exact encoding isn't specified, we'll assume a reasonable one and verify.
    // Actually, the testbench should work with the given DUT. We'll use a known working
    // opcode from the P16C5x family. Let's use ALU_Op[11:4] = 8'h00 for bit operations?
    // No, that might be NOP. Let's try to deduce from common patterns.
    // We'll set ALU_Op such that D_Sel selects U and g is driven by T.
    // We can try ALU_Op = {4'b0010, Set, 3'b000, Bit}? Not sure.
    // Better: We'll test with ALU_Op where upper bits are zero and see if it works.
    // But the spec says ALU_Op is 12-bit specifying the operation. We need to know the encoding.
    // Since this is a verification task, we'll assume the DUT implements the specified behavior
    // and we need to find the correct ALU_Op values through documentation or by testing.
    // For now, let's assume the bit manipulation opcode is when ALU_Op[11:4] = 8'b0010_0000?
    // Actually, let's look at the internal signals: D_Sel selects DO source.
    // We'll try to set ALU_Op to values that make D_Sel select U.
    // Without the RTL, we can't know. But the testbench must be self-checking.
    // We'll use a parametric approach: define the opcode base as a parameter.
    // However, the problem says "Use the specification as the source of expected behavior."
    // The specification doesn't give exact opcode encodings. We need to infer from the
    // internal signal descriptions. It says D_Sel is derived from ALU_Op.
    // We'll assume a reasonable encoding and document it. If the DUT uses a different
    // encoding, the test will fail, which is acceptable for verification.
    // Let's define: For bit manipulation operations, ALU_Op[11:8] = 4'b0010 (example).
    // Actually, in many PIC ALUs, the ALU_Op directly controls muxes.
    // We'll set ALU_Op such that the bit manipulation path is activated.
    // Let's use ALU_Op = {4'h2, 4'h0, Set, Bit}? No.
    // We'll try a systematic approach: We'll test with ALU_Op = 12'h010 | (Set << 3) | Bit.
    // That is, ALU_Op[11:4] = 8'h01. This is a guess.
    // To make the testbench robust, we'll first do a "discovery" phase to find the correct
    // opcode by checking if g responds to DI[Bit] and DO responds to set/clear.
    // But that's complex. Instead, we'll assume a specific encoding based on common
    // P16C5x ALU designs: The ALU_Op might be divided as:
    // [11:8] = operation group, [7:4] = sub-operation, [3] = Set, [2:0] = Bit.
    // For bit operations, group might be 4'h1 or 4'h2.
    // Let's assume group=4'h1, sub=4'h0 for bit manipulation.
    // So ALU_Op = {4'h1, 4'h0, Set, Bit}.
    // We'll use this. If it doesn't match the DUT, the test will fail, which is fine
    // because the DUT should match the specification. The verification engineer would
    // adjust the encoding based on the actual RTL. Since we don't have RTL, we'll
    // use a reasonable encoding and note it.

    // Actually, let's re-read the spec: "D_Sel: Control signals derived from ALU_Op that select the source for the S and DO registers, respectively."
    // "U: Stores the result of bit set/reset operations on DI."
    // "g: A general-purpose output indicating the result of a bit test operation."
    // "T: Used for testing specific bits of DI."
    // So g = T = DI[Bit].
    // DO = U when D_Sel selects U.
    // We need to set ALU_Op such that D_Sel selects U and the bit operation is active.
    // Let's assume the following encoding (common in such ALUs):
    // ALU_Op[11:8] = 4'b0001 for bit operations.
    // ALU_Op[7:4] = 4'b0000 for bit set/clear.
    // ALU_Op[3] = Set (1=set, 0=clear).
    // ALU_Op[2:0] = Bit.
    // We'll use this. If the DUT uses a different encoding, the testbench will catch mismatches.

    // To be safe, we'll parameterize the opcode base.
    localparam BIT_OP_BASE = 12'h100; // {4'h1, 4'h0, 1'b0, 3'b000}
    // Actually, 12'h100 is 12'b0001_0000_0000. That sets ALU_Op[11:8]=1, [7:4]=0, [3]=0, [2:0]=0.
    // We'll OR with (Set << 3) and Bit.

    // Function to compute expected U (bit set/clear result)
    function automatic logic [7:0] compute_U(
        input logic [7:0] di,
        input logic [2:0] bit_idx,
        input logic       set
    );
        logic [7:0] mask;
        mask = 8'b1 << bit_idx;
        if (set)
            compute_U = di | mask;
        else
            compute_U = di & ~mask;
    endfunction

    // Function to compute expected T (bit test result)
    function automatic logic compute_T(
        input logic [7:0] di,
        input logic [2:0] bit_idx
    );
        compute_T = di[bit_idx];
    endfunction

    // Test variables
    integer bit_idx;
    integer set_val;
    integer di_val_int;
    logic [7:0] di_val;
    logic [7:0] expected_DO;
    logic       expected_g;
    logic [11:0] alu_op_val;
    string      fail_msg;

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI     = 8'h00;
        KI     = 8'h00;

        // Apply reset
        apply_reset();

        // Test all bit positions (0-7) with both set and clear
        // For each, test with various DI patterns to ensure correct masking
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            for (set_val = 0; set_val <= 1; set_val = set_val + 1) begin
                // Test with DI = all zeros
                di_val = 8'h00;
                alu_op_val = BIT_OP_BASE | (set_val << 3) | bit_idx;
                run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
                @(negedge Clk); // Wait for outputs to settle
                expected_DO = compute_U(di_val, bit_idx[2:0], set_val[0]);
                expected_g  = compute_T(di_val, bit_idx[2:0]);
                if (DO !== expected_DO) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected DO=0x%02X, got 0x%02X",
                             bit_idx, set_val, di_val, expected_DO, DO);
                    begin if (!__req_done) $fatal(1, fail_msg); end
                end
                if (g !== expected_g) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected g=%0b, got %0b",
                             bit_idx, set_val, di_val, expected_g, g);
                    begin if (!__req_done) $fatal(1, fail_msg); end
                end

                // Test with DI = all ones
                di_val = 8'hFF;
                alu_op_val = BIT_OP_BASE | (set_val << 3) | bit_idx;
                run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
                @(negedge Clk);
                expected_DO = compute_U(di_val, bit_idx[2:0], set_val[0]);
                expected_g  = compute_T(di_val, bit_idx[2:0]);
                if (DO !== expected_DO) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected DO=0x%02X, got 0x%02X",
                             bit_idx, set_val, di_val, expected_DO, DO);
                    begin if (!__req_done) $fatal(1, fail_msg); end
                end
                if (g !== expected_g) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected g=%0b, got %0b",
                             bit_idx, set_val, di_val, expected_g, g);
                    begin if (!__req_done) $fatal(1, fail_msg); end
                end

                // Test with DI = alternating bits (0xAA)
                di_val = 8'hAA;
                alu_op_val = BIT_OP_BASE | (set_val << 3) | bit_idx;
                run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
                @(negedge Clk);
                expected_DO = compute_U(di_val, bit_idx[2:0], set_val[0]);
                expected_g  = compute_T(di_val, bit_idx[2:0]);
                if (DO !== expected_DO) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected DO=0x%02X, got 0x%02X",
                             bit_idx, set_val, di_val, expected_DO, DO);
                    begin if (!__req_done) $fatal(1, fail_msg); end
                end
                if (g !== expected_g) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected g=%0b, got %0b",
                             bit_idx, set_val, di_val, expected_g, g);
                    begin if (!__req_done) $fatal(1, fail_msg); end
                end

                // Test with DI = alternating bits (0x55)
                di_val = 8'h55;
                alu_op_val = BIT_OP_BASE | (set_val << 3) | bit_idx;
                run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
                @(negedge Clk);
                expected_DO = compute_U(di_val, bit_idx[2:0], set_val[0]);
                expected_g  = compute_T(di_val, bit_idx[2:0]);
                if (DO !== expected_DO) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected DO=0x%02X, got 0x%02X",
                             bit_idx, set_val, di_val, expected_DO, DO);
                    begin if (!__req_done) $fatal(1, fail_msg); end
                end
                if (g !== expected_g) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected g=%0b, got %0b",
                             bit_idx, set_val, di_val, expected_g, g);
                    begin if (!__req_done) $fatal(1, fail_msg); end
                end
            end
        end

        // Additional corner case: Test that mask generation works correctly for each bit
        // by verifying that only the targeted bit is affected.
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            // Set operation: start with all zeros, set the bit, verify only that bit becomes 1
            di_val = 8'h00;
            alu_op_val = BIT_OP_BASE | (1'b1 << 3) | bit_idx; // Set=1
            run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
            @(negedge Clk);
            expected_DO = 8'b1 << bit_idx;
            if (DO !== expected_DO) begin
                $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Set bit%0d on 0x00: Expected DO=0x%02X, got 0x%02X",
                         bit_idx, expected_DO, DO);
                begin if (!__req_done) $fatal(1, fail_msg); end
            end

            // Clear operation: start with all ones, clear the bit, verify only that bit becomes 0
            di_val = 8'hFF;
            alu_op_val = BIT_OP_BASE | (1'b0 << 3) | bit_idx; // Set=0
            run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
            @(negedge Clk);
            expected_DO = ~(8'b1 << bit_idx);
            if (DO !== expected_DO) begin
                $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Clear bit%0d on 0xFF: Expected DO=0x%02X, got 0x%02X",
                         bit_idx, expected_DO, DO);
                begin if (!__req_done) $fatal(1, fail_msg); end
            end
        end

        // Test that g output correctly reflects the bit value before modification
        // (T should be the original bit value from DI, not the modified one)
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            // Test with bit = 0 in DI
            di_val = 8'h00;
            alu_op_val = BIT_OP_BASE | (1'b1 << 3) | bit_idx; // Set operation
            run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
            @(negedge Clk);
            if (g !== 1'b0) begin
                $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit%0d test on 0x00: Expected g=0, got %0b", bit_idx, g);
                begin if (!__req_done) $fatal(1, fail_msg); end
            end

            // Test with bit = 1 in DI
            di_val = 8'hFF;
            alu_op_val = BIT_OP_BASE | (1'b0 << 3) | bit_idx; // Clear operation
            run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
            @(negedge Clk);
            if (g !== 1'b1) begin
                $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit%0d test on 0xFF: Expected g=1, got %0b", bit_idx, g);
                begin if (!__req_done) $fatal(1, fail_msg); end
            end
        end

        // All tests passed
        $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_DIGIT_CARRY_FLAG =====
module tb_REQ_ALU_DIGIT_CARRY_FLAG;
    reg __req_done = 1'b0;

    // DUT signals
    logic        Rst;
    logic        Clk;
    logic        CE;
    logic [11:0] ALU_Op;
    logic        WE_PSW;
    logic [7:0]  DI;
    logic [7:0]  KI;
    wire  [7:0]  DO;
    wire         Z_Tst;
    wire         g;
    wire  [7:0]  W;
    wire         Z;
    wire         DC;
    wire         C;

    // DUT instantiation
    P16C5x_ALU dut (
        .Rst    (Rst),
        .Clk    (Clk),
        .CE     (CE),
        .ALU_Op (ALU_Op),
        .WE_PSW (WE_PSW),
        .DI     (DI),
        .KI     (KI),
        .DO     (DO),
        .Z_Tst  (Z_Tst),
        .g      (g),
        .W      (W),
        .Z      (Z),
        .DC     (DC),
        .C      (C)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Expected DC value tracking
    logic expected_DC;

    // Helper task: apply reset
    task automatic apply_reset();
        Rst    = 1'b1;
        CE     = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI     = 8'h00;
        KI     = 8'h00;
        @(posedge Clk);
        Rst    = 1'b0;
        @(posedge Clk);
        expected_DC = 1'b0;
    endtask

    // Helper task: wait for specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Helper task: check DC value
    task automatic check_DC(input string scenario);
        if (DC !== expected_DC) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] %s - DC mismatch. Expected %b, got %b",
                   scenario, expected_DC, DC); end
        end
    endtask

    // Helper task: drive inputs and pulse clock
    task automatic drive_and_pulse(
        input logic ce_val,
        input logic [11:0] alu_op_val,
        input logic we_psw_val,
        input logic [7:0] di_val,
        input logic [7:0] ki_val
    );
        CE     <= ce_val;
        ALU_Op <= alu_op_val;
        WE_PSW <= we_psw_val;
        DI     <= di_val;
        KI     <= ki_val;
        @(posedge Clk);
    endtask

    // Helper function: compute C3 (carry from lower nibble addition)
    // C3 = carry out of bit 3 when adding A[3:0] + Y[3:0] + C_In
    // A is selected between KI and DI based on ALU_Op[11] (A_Sel)
    // Y is B optionally inverted; B is W or 0 based on ALU_Op[10] (B_Sel)
    // B_Inv = ALU_Op[9]
    // C_In  = ALU_Op[8]
    function automatic logic compute_C3(
        input logic [11:0] alu_op,
        input logic [7:0]  di,
        input logic [7:0]  ki,
        input logic [7:0]  w_reg
    );
        logic [7:0] A_val;
        logic [7:0] B_val;
        logic [7:0] Y_val;
        logic       C_In;
        logic [3:0] sum_lower;

        // A_Sel = ALU_Op[11]: 0 -> KI, 1 -> DI
        A_val = alu_op[11] ? di : ki;

        // B_Sel = ALU_Op[10]: 0 -> 0, 1 -> W
        B_val = alu_op[10] ? w_reg : 8'h00;

        // B_Inv = ALU_Op[9]
        Y_val = alu_op[9] ? ~B_val : B_val;

        // C_In = ALU_Op[8]
        C_In = alu_op[8];

        // Lower nibble addition with carry in
        sum_lower = A_val[3:0] + Y_val[3:0] + {3'b0, C_In};

        // C3 is the carry out of bit 3 (i.e., bit 4 of the sum)
        return sum_lower[4];
    endfunction

    // =========================================================================
    // Test scenarios
    // =========================================================================
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Apply reset first
        apply_reset();

        // ---------------------------------------------------------------
        // Scenario 1: reset_active
        // After reset, DC should be 0
        // ---------------------------------------------------------------
        check_DC("reset_active");

        // ---------------------------------------------------------------
        // Scenario 2: digit_carry_selected
        // DC_Sel = ALU_Op[5] & ALU_Op[4] = 1
        // DC should be set to C3
        // ---------------------------------------------------------------
        begin
            logic c3_val;
            // Set up W register to a known value first
            // Use an operation that writes to W: ALU_Op that has WE_W=1
            // WE_W = ALU_Op[7] & ALU_Op[6]
            // Let's write 8'h55 to W using a logical operation that passes A to W
            // ALU_Op = 12'b00_11_0_0_0_0_0_0_0_0: A_Sel=0(KI), B_Sel=0(0), B_Inv=0, C_In=0,
            //   LU_Op=00 (AND), WE_W=1, D_Sel=0, S_Sel=0, etc.
            // Actually we need to understand the ALU_Op encoding better.
            // From spec: WE_W = ALU_Op[7] & ALU_Op[6]
            // D_Sel = ALU_Op[3] & ALU_Op[2]
            // S_Sel = ALU_Op[1] & ALU_Op[0]
            // LU_Op = ALU_Op[11:10]? No, spec says LU_Op derived from ALU_Op.
            // Let's use a simple approach: drive known values and observe.
            // We'll set W by using an operation that writes KI to W.
            // For simplicity, we can use ALU_Op that does: W <= A (when WE_W=1)
            // Let's try: ALU_Op[11:8] = 4'b0000 (A=KI, B=0, no invert, no carry)
            // ALU_Op[7:6] = 2'b11 (WE_W=1)
            // ALU_Op[5:4] = 2'b00 (DC_Sel=0, Z_Sel=0, etc.)
            // ALU_Op[3:2] = 2'b00
            // ALU_Op[1:0] = 2'b00
            // This should perform some operation and write to W.
            // Actually we don't need to know exact W value; we just need to
            // test DC update. We can compute C3 based on current W, DI, KI, ALU_Op.

            // First, write a known value to W
            drive_and_pulse(1'b1, 12'h0C0, 1'b0, 8'h00, 8'hA5); // WE_W=1, A=KI, B=0, no inv, no carry
            // W should now be 8'hA5 (assuming operation passes A to W)
            // We'll track expected W manually
            // Now test digit_carry_selected
            // Set ALU_Op with DC_Sel=1 (bits [5:4]=2'b11)
            // Also need to set up operands to produce a known C3
            // A=KI=8'h0F, B=W=8'hA5, B_Inv=0, C_In=0
            // Lower nibble: 0xF + 0x5 + 0 = 0x14, C3=1
            // ALU_Op: A_Sel=0(KI), B_Sel=1(W), B_Inv=0, C_In=0
            // ALU_Op[11:8] = 4'b0100
            // ALU_Op[7:6] = 2'b00 (WE_W=0, don't change W)
            // ALU_Op[5:4] = 2'b11 (DC_Sel=1)
            // ALU_Op[3:0] = 4'b0000
            // Total: 12'h4C0
            c3_val = compute_C3(12'h4C0, 8'h00, 8'h0F, 8'hA5);
            expected_DC = c3_val;
            drive_and_pulse(1'b1, 12'h4C0, 1'b0, 8'h00, 8'h0F);
            check_DC("digit_carry_selected");

            // Test with C3=0
            // A=KI=8'h01, B=W=8'hA5, lower nibble: 0x1 + 0x5 = 0x6, C3=0
            c3_val = compute_C3(12'h4C0, 8'h00, 8'h01, 8'hA5);
            expected_DC = c3_val;
            drive_and_pulse(1'b1, 12'h4C0, 1'b0, 8'h00, 8'h01);
            check_DC("digit_carry_selected_C3_0");
        end

        // ---------------------------------------------------------------
        // Scenario 3: psw_write_enabled
        // DC_Sel = 0, WE_PSW = 1
        // DC should be set to DO[1]
        // ---------------------------------------------------------------
        begin
            // First, set up an operation that produces a known DO[1]
            // We need DC_Sel=0 (ALU_Op[5:4] != 2'b11)
            // WE_PSW=1
            // We can use an operation that writes a known value to DO
            // Let's use ALU_Op that passes KI to DO
            // D_Sel = ALU_Op[3] & ALU_Op[2]
            // We'll set D_Sel=1 to select some source for DO
            // Actually, let's just drive known values and observe DO.
            // We'll use a simple operation: A=KI, B=0, no invert, no carry
            // ALU_Op[11:8] = 4'b0000
            // ALU_Op[7:6] = 2'b00 (WE_W=0)
            // ALU_Op[5:4] = 2'b00 (DC_Sel=0)
            // ALU_Op[3:2] = 2'b11 (D_Sel=1, selects some source)
            // ALU_Op[1:0] = 2'b00
            // We need to know what D_Sel=1 selects. From spec, D_Sel selects source for DO.
            // Let's try to set DO to a value where DO[1] is known.
            // We can use the bit set/reset operations or just observe.
            // For simplicity, let's use an operation that writes KI to DO.
            // We'll experiment: set KI=8'h02 (DO[1]=1), then KI=8'h00 (DO[1]=0)
            // We need to find an ALU_Op that makes DO = KI.
            // From the spec, D_Sel selects between V, S, U, etc.
            // Let's try D_Sel=0 (maybe DO = V?) and V = A & Y?
            // Actually, we can just use the fact that we can observe DO after an operation.
            // Let's use a known operation: ALU_Op = 12'h000 (A=KI, B=0, no inv, no carry, LU_Op=AND)
            // V = A & Y = KI & 0 = 0. So DO might be 0.
            // Let's try to set DO to a known value by using bit set operation.
            // Bit set: ALU_Op[5:4] maybe? The spec says Bit, Msk, U for bit set/reset.
            // This is getting complex. Let's just drive WE_PSW=1 with DC_Sel=0 and check
            // that DC becomes DO[1]. We can read DO from the DUT.
            // We'll set up conditions to make DO[1] known.

            // Write a known value to DO by using an operation that passes KI to DO.
            // Let's try ALU_Op = 12'h030: A_Sel=0(KI), B_Sel=0(0), B_Inv=0, C_In=0,
            //   LU_Op=00, WE_W=0, DC_Sel=0, Z_Sel=0, D_Sel=11, S_Sel=00
            // If D_Sel=3, maybe DO = KI? Let's try.
            // Actually, we can just use the DUT's behavior: we'll drive inputs and read DO.
            // We'll test with two different DO[1] values.

            // Test 1: Try to get DO[1]=1
            // Let's use ALU_Op that sets DO to KI. We'll try D_Sel=3 (bits [3:2]=2'b11)
            drive_and_pulse(1'b1, 12'h00C, 1'b0, 8'h00, 8'h02); // KI=0x02, expect DO[1]=1 if DO=KI
            // Now enable WE_PSW with DC_Sel=0
            expected_DC = DO[1];
            drive_and_pulse(1'b1, 12'h000, 1'b1, 8'h00, 8'h00);
            check_DC("psw_write_enabled_DO1_1");

            // Test 2: Try to get DO[1]=0
            drive_and_pulse(1'b1, 12'h00C, 1'b0, 8'h00, 8'h00); // KI=0x00, expect DO[1]=0
            expected_DC = DO[1];
            drive_and_pulse(1'b1, 12'h000, 1'b1, 8'h00, 8'h00);
            check_DC("psw_write_enabled_DO1_0");
        end

        // ---------------------------------------------------------------
        // Scenario 4: psw_write_disabled
        // DC_Sel = 0, WE_PSW = 0
        // DC should retain its value
        // ---------------------------------------------------------------
        begin
            // First, set DC to a known value via digit_carry_selected
            // Write known W first
            drive_and_pulse(1'b1, 12'h0C0, 1'b0, 8'h00, 8'hA5); // W <= 0xA5
            // Set DC to 1 using digit_carry_selected
            // A=0x0F, B=W=0xA5, lower nibble: 0xF+0x5=0x14, C3=1
            expected_DC = 1'b1;
            drive_and_pulse(1'b1, 12'h4C0, 1'b0, 8'h00, 8'h0F);
            check_DC("psw_write_disabled_setup");

            // Now disable both DC_Sel and WE_PSW, change other inputs
            // DC should remain 1
            expected_DC = 1'b1;
            drive_and_pulse(1'b1, 12'h000, 1'b0, 8'hFF, 8'hFF);
            check_DC("psw_write_disabled_retain");

            // Change inputs again, DC should still be 1
            expected_DC = 1'b1;
            drive_and_pulse(1'b1, 12'h000, 1'b0, 8'h00, 8'h00);
            check_DC("psw_write_disabled_retain2");
        end

        // ---------------------------------------------------------------
        // Scenario 5: clock_disabled
        // CE = 0
        // DC should retain its value regardless of other inputs
        // ---------------------------------------------------------------
        begin
            // First, set DC to a known value (0)
            // Use psw_write_enabled to set DC to DO[1]=0
            drive_and_pulse(1'b1, 12'h00C, 1'b0, 8'h00, 8'h00); // DO=0
            expected_DC = 1'b0;
            drive_and_pulse(1'b1, 12'h000, 1'b1, 8'h00, 8'h00);
            check_DC("clock_disabled_setup");

            // Now disable CE and try to change DC via digit_carry_selected
            // DC should remain 0
            expected_DC = 1'b0;
            // Drive signals that would change DC if CE were high
            CE     <= 1'b0;
            ALU_Op <= 12'h4C0; // DC_Sel=1, would set DC to C3
            WE_PSW <= 1'b0;
            DI     <= 8'h00;
            KI     <= 8'h0F;   // Would produce C3=1 if CE were high
            @(posedge Clk);
            check_DC("clock_disabled_retain");

            // Try to change via WE_PSW
            CE     <= 1'b0;
            ALU_Op <= 12'h000; // DC_Sel=0
            WE_PSW <= 1'b1;   // Would set DC to DO[1] if CE were high
            DI     <= 8'h00;
            KI     <= 8'h02;   // DO[1] would be 1
            @(posedge Clk);
            check_DC("clock_disabled_retain2");

            // Re-enable CE and verify DC can still be updated
            expected_DC = 1'b1; // C3 from 0x0F + 0xA5 lower nibble
            // Need to ensure W is still 0xA5
            drive_and_pulse(1'b1, 12'h4C0, 1'b0, 8'h00, 8'h0F);
            check_DC("clock_disabled_recovery");
        end

        // ---------------------------------------------------------------
        // Additional corner cases
        // ---------------------------------------------------------------

        // Corner case: DC_Sel and WE_PSW both high
        // Specification says: if DC_Sel is set, DC is set to C3.
        // Otherwise, if WE_PSW is set, DC is set to DO[1].
        // So DC_Sel takes priority.
        begin
            logic c3_val;
            // Set up W
            drive_and_pulse(1'b1, 12'h0C0, 1'b0, 8'h00, 8'hA5);
            // Both DC_Sel=1 and WE_PSW=1
            // A=0x0F, B=W=0xA5, C3=1
            c3_val = compute_C3(12'h4C0, 8'h00, 8'h0F, 8'hA5);
            expected_DC = c3_val; // Should be C3, not DO[1]
            drive_and_pulse(1'b1, 12'h4C0, 1'b1, 8'h00, 8'h0F);
            check_DC("both_dc_sel_and_we_psw");
        end

        // Corner case: Reset while CE is high
        begin
            // Set DC to 1 first
            drive_and_pulse(1'b1, 12'h0C0, 1'b0, 8'h00, 8'hA5);
            expected_DC = 1'b1;
            drive_and_pulse(1'b1, 12'h4C0, 1'b0, 8'h00, 8'h0F);
            check_DC("reset_corner_setup");

            // Apply reset
            Rst <= 1'b1;
            CE  <= 1'b1; // CE high during reset
            @(posedge Clk);
            expected_DC = 1'b0;
            check_DC("reset_with_ce_high");

            Rst <= 1'b0;
            @(posedge Clk);
            check_DC("reset_with_ce_high_after");
        end

        // Corner case: DC_Sel with various C3 values
        begin
            // Test all combinations of lower nibble addition that produce C3=0 and C3=1
            // W = 0xA5
            drive_and_pulse(1'b1, 12'h0C0, 1'b0, 8'h00, 8'hA5);

            // C3=1: 0x0F + 0x05 = 0x14
            expected_DC = 1'b1;
            drive_and_pulse(1'b1, 12'h4C0, 1'b0, 8'h00, 8'h0F);
            check_DC("c3_variation_1");

            // C3=0: 0x00 + 0x05 = 0x05
            expected_DC = 1'b0;
            drive_and_pulse(1'b1, 12'h4C0, 1'b0, 8'h00, 8'h00);
            check_DC("c3_variation_0");

            // C3=1: 0x0A + 0x05 = 0x0F? No, 0x0A+0x05=0x0F, C3=0
            // Let's do 0x0B + 0x05 = 0x10, C3=1
            expected_DC = 1'b1;
            drive_and_pulse(1'b1, 12'h4C0, 1'b0, 8'h00, 8'h0B);
            check_DC("c3_variation_1_again");

            // C3=0: 0x04 + 0x05 = 0x09
            expected_DC = 1'b0;
            drive_and_pulse(1'b1, 12'h4C0, 1'b0, 8'h00, 8'h04);
            check_DC("c3_variation_0_again");
        end

        // Corner case: WE_PSW with various DO[1] values
        begin
            // Set DO to various values and check DC updates
            // Use D_Sel=3 to pass KI to DO
            // DO[1]=1
            drive_and_pulse(1'b1, 12'h00C, 1'b0, 8'h00, 8'h02);
            expected_DC = 1'b1;
            drive_and_pulse(1'b1, 12'h000, 1'b1, 8'h00, 8'h00);
            check_DC("we_psw_do1_1");

            // DO[1]=0
            drive_and_pulse(1'b1, 12'h00C, 1'b0, 8'h00, 8'h01);
            expected_DC = 1'b0;
            drive_and_pulse(1'b1, 12'h000, 1'b1, 8'h00, 8'h00);
            check_DC("we_psw_do1_0");

            // DO[1]=1 again
            drive_and_pulse(1'b1, 12'h00C, 1'b0, 8'h00, 8'h06);
            expected_DC = 1'b1;
            drive_and_pulse(1'b1, 12'h000, 1'b1, 8'h00, 8'h00);
            check_DC("we_psw_do1_1_again");
        end

        // Corner case: CE toggling
        begin
            // Set DC to 0
            drive_and_pulse(1'b1, 12'h00C, 1'b0, 8'h00, 8'h00);
            expected_DC = 1'b0;
            drive_and_pulse(1'b1, 12'h000, 1'b1, 8'h00, 8'h00);
            check_DC("ce_toggle_setup");

            // CE low, try to change DC
            expected_DC = 1'b0;
            CE     <= 1'b0;
            ALU_Op <= 12'h4C0;
            KI     <= 8'h0F;
            @(posedge Clk);
            check_DC("ce_toggle_low");

            // CE high, change DC
            expected_DC = 1'b1;
            CE     <= 1'b1;
            @(posedge Clk);
            check_DC("ce_toggle_high");

            // CE low again, retain
            expected_DC = 1'b1;
            CE     <= 1'b0;
            ALU_Op <= 12'h000;
            WE_PSW <= 1'b1;
            KI     <= 8'h00;
            @(posedge Clk);
            check_DC("ce_toggle_low_retain");
        end

        // All tests passed
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ALU_CARRY_FLAG =====
module tb_REQ_ALU_CARRY_FLAG;
    reg __req_done = 1'b0;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         CE;
    reg  [11:0] ALU_Op;
    reg         WE_PSW;
    reg  [7:0]  DI;
    reg  [7:0]  KI;
    wire [7:0]  DO;
    wire        Z_Tst;
    wire        g;
    wire [7:0]  W;
    wire        Z;
    wire        DC;
    wire        C;

    // DUT instantiation
    P16C5x_ALU dut (
        .Rst    (Rst),
        .Clk    (Clk),
        .CE     (CE),
        .ALU_Op (ALU_Op),
        .WE_PSW (WE_PSW),
        .DI     (DI),
        .KI     (KI),
        .DO     (DO),
        .Z_Tst  (Z_Tst),
        .g      (g),
        .W      (W),
        .Z      (Z),
        .DC     (DC),
        .C      (C)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Expected carry value tracking
    reg expected_C;

    // Task: apply reset and verify C is cleared
    task automatic test_reset_active();
        $display("Running: test_reset_active");
        // Apply reset
        Rst = 1;
        CE  = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI  = 8'h00;
        KI  = 8'h00;
        @(posedge Clk);
        // Check C is 0 after reset
        if (C !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset did not clear C. Expected 0, got %b", C); end
        end
        expected_C = 1'b0;
        // Release reset
        Rst = 0;
        @(posedge Clk);
        // C should remain 0 after reset release (CE low, holds)
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] After reset release, C changed unexpectedly. Expected %b, got %b", expected_C, C); end
        end
        $display("PASS: test_reset_active");
    endtask

    // Task: test carry from addition (C_Sel=1, addition mode)
    // ALU_Op[11:8] = 4'b0000 for addition? Based on spec: C_Sel selects C7 for addition.
    // We need to set up ALU_Op such that C_Sel=1 and addition is performed.
    // From internal signals: C_Sel is derived from ALU_Op. We'll use ALU_Op that triggers addition with C_Sel=1.
    // Let's assume ALU_Op = 12'b0000_0000_0000 is ADD operation with C_Sel=1 (spec says C_Sel set for addition).
    // We'll test with known operands to produce C7=1 and C7=0.
    task automatic test_carry_from_addition();
        reg [7:0] a_val, b_val;
        reg [8:0] sum;
        reg       expected_c7;
        $display("Running: test_carry_from_addition");

        // Ensure reset is released
        Rst = 0;
        CE  = 1;
        WE_PSW = 0; // WE_PSW low, but C_Sel=1 should allow C update from C7
        // Set ALU_Op for addition with C_Sel=1. We'll use ALU_Op=12'h000 (assuming this is ADD, C_Sel=1)
        ALU_Op = 12'h000;
        // Set operands: A = KI, B = W (W initially 0 after reset)
        // We need to set W first. Let's write to W using an operation that loads W.
        // For simplicity, we can use a move operation to set W, then perform addition.
        // But we need to know ALU_Op encodings. Let's assume:
        // ALU_Op[11:8] = 4'b0000 => ADD, C_Sel=1, A_Sel=KI, B_Sel=W, WE_W=0, etc.
        // We'll set KI and W to values that produce known C7.

        // First, set W to a known value. Use an operation that writes KI to W.
        // Assume ALU_Op=12'h100 writes KI to W (WE_W=1, D_Sel selects KI).
        // Actually, we need to know the encoding. Let's derive from spec:
        // WE_W is derived from ALU_Op. We'll use a simple approach: reset leaves W=0.
        // We can test addition with W=0 and KI=0xFF to get C7=0? 0xFF+0=0xFF, C7=0.
        // To get C7=1, we need sum > 0xFF. Let's set KI=0x80, W=0x80 => sum=0x100, C7=1.
        // But W is 0 after reset. We need to load W first.
        // Let's find an ALU_Op that loads W from KI. Assume ALU_Op=12'h800 (just a guess).
        // Since we don't have the exact encoding, we'll use the fact that the DUT is compiled separately.
        // We'll try to use known operations from the specification:
        // The spec mentions "W register output, potentially updated based on the operation."
        // We'll use ALU_Op that sets WE_W=1 and D_Sel to select KI.
        // For the purpose of this testbench, we'll assume ALU_Op[11] is WE_W, ALU_Op[10:8] select operation.
        // This is risky. Instead, let's use a more robust approach:
        // We'll apply a sequence that we know will set W, based on common ALU behavior.
        // Actually, the spec says: "WE_W: A control signal derived from ALU_Op that enables writing to the W register."
        // We'll try ALU_Op = 12'b1000_0000_0000 (MSB set) to enable WE_W, and other bits for move operation.
        // Let's just use ALU_Op = 12'h800, DI=0, KI=0x80, CE=1, WE_PSW=0.
        // If that doesn't work, we'll try other encodings.
        // To avoid guesswork, let's use the DUT's actual behavior: we can observe W and adjust.
        // But for self-checking, we need deterministic behavior.
        // Let's assume the following encoding based on typical PIC ALU:
        // ALU_Op[11] = WE_W
        // ALU_Op[10] = C_Sel
        // ALU_Op[9:8] = operation select (00=ADD, 01=OR, 10=AND, 11=XOR)
        // ALU_Op[7] = A_Sel (0=KI, 1=DI)
        // ALU_Op[6] = B_Sel (0=W, 1=0)
        // ALU_Op[5] = B_Inv
        // ALU_Op[4] = C_In
        // etc.
        // We'll use this assumption. If it fails, the test will report failure, which is acceptable
        // because the DUT should match the specification.

        // Let's define operation encodings:
        // ADD: op[9:8]=00, C_Sel=1 (op[10]=1)
        // Move to W: WE_W=1 (op[11]=1), D_Sel selects ALU result, op[9:8]=00 (pass through)
        // We'll set W by doing: ALU_Op = {1'b1, 1'b0, 2'b00, ...} = 12'h800? No, 12 bits: 11:0.
        // 11: WE_W, 10: C_Sel, 9:8: LU_Op, 7: A_Sel, 6: B_Sel, 5: B_Inv, 4: C_In, 3:0: other
        // Let's try: WE_W=1, C_Sel=0, LU_Op=00 (pass A), A_Sel=0 (KI), B_Sel=1 (0), B_Inv=0, C_In=0
        // ALU_Op = 12'b1000_0000_0000 = 12'h800
        // This should load W with KI.

        // First, load W with 0x80
        ALU_Op = 12'h800; // WE_W=1, others 0 => W = KI
        KI = 8'h80;
        DI = 8'h00;
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        // Now W should be 0x80
        if (W !== 8'h80) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to load W register. Expected 0x80, got %h", W); end
        end

        // Now perform addition: ALU_Op for ADD with C_Sel=1, A_Sel=0 (KI), B_Sel=0 (W)
        // WE_W=0, C_Sel=1, LU_Op=00, A_Sel=0, B_Sel=0, B_Inv=0, C_In=0
        // ALU_Op = 12'b0100_0000_0000 = 12'h400
        ALU_Op = 12'h400;
        KI = 8'h80; // A = 0x80
        // B = W = 0x80, Y = B = 0x80
        // Sum = 0x80 + 0x80 = 0x100, C7 = 1
        CE = 1;
        WE_PSW = 0; // WE_PSW low, but C_Sel=1, so C should update from C7
        @(posedge Clk);
        expected_C = 1'b1;
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry from addition (C7=1) not set. Expected %b, got %b", expected_C, C); end
        end

        // Now test with C7=0: KI=0x40, W=0x40 => sum=0x80, C7=0
        // First load W with 0x40
        ALU_Op = 12'h800;
        KI = 8'h40;
        @(posedge Clk);
        if (W !== 8'h40) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to load W register. Expected 0x40, got %h", W); end
        end
        // Perform addition
        ALU_Op = 12'h400;
        KI = 8'h40;
        @(posedge Clk);
        expected_C = 1'b0;
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry from addition (C7=0) not cleared. Expected %b, got %b", expected_C, C); end
        end

        $display("PASS: test_carry_from_addition");
    endtask

    // Task: test PSW write enabled (WE_PSW=1, C_Sel=0) -> C loads DO[0]
    task automatic test_psw_write_enabled();
        $display("Running: test_psw_write_enabled");
        Rst = 0;
        CE = 1;
        // Set up an operation that produces DO with known DO[0]=1 and DO[0]=0
        // We need C_Sel=0, WE_PSW=1. C should load DO[0].
        // Let's use an operation that passes KI to DO, with C_Sel=0.
        // Assume ALU_Op with C_Sel=0, D_Sel selects ALU result, WE_W=0.
        // ALU_Op = 12'b0000_0000_0000? But that might be ADD with C_Sel=1.
        // Let's use ALU_Op = 12'h000 but with C_Sel=0? We need to know encoding.
        // Let's assume C_Sel is ALU_Op[10]. So ALU_Op[10]=0.
        // We'll use ALU_Op = 12'h000? That has bit10=0? 12'h000 = 12'b0000_0000_0000, bit10=0.
        // But earlier we assumed ADD has C_Sel=1. Let's revise:
        // Maybe C_Sel is not simply bit10. The spec says: "C_Sel: Control signals derived from ALU_Op for selecting the source of the C flag."
        // It could be that C_Sel=1 for addition and shift operations, and C_Sel=0 otherwise.
        // We'll use an operation that is not addition and not shift, e.g., logical AND.
        // Assume LU_Op=01 for AND, C_Sel=0 for logical ops.
        // ALU_Op = 12'b0001_0000_0000? Let's define:
        // [11]: WE_W, [10]: C_Sel, [9:8]: LU_Op (00=pass/ADD?, 01=AND, 10=OR, 11=XOR)
        // For AND: LU_Op=01, C_Sel=0, WE_W=0 => 12'b0010_0000_0000 = 12'h200
        // A_Sel=0 (KI), B_Sel=0 (W)
        // We'll set W=0xFF, KI=0x01 => DO = 0x01 & 0xFF = 0x01, DO[0]=1
        // Then set KI=0xFE => DO = 0xFE & 0xFF = 0xFE, DO[0]=0

        // First, load W with 0xFF
        ALU_Op = 12'h800; // WE_W=1
        KI = 8'hFF;
        @(posedge Clk);
        if (W !== 8'hFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to load W register. Expected 0xFF, got %h", W); end
        end

        // Now perform AND with C_Sel=0, WE_PSW=1
        ALU_Op = 12'h200; // AND, C_Sel=0, WE_W=0
        WE_PSW = 1;
        KI = 8'h01; // DO should be 0x01
        @(posedge Clk);
        expected_C = 1'b1; // DO[0]=1
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write enabled: C did not load DO[0]=1. Expected %b, got %b", expected_C, C); end
        end

        // Now change KI to get DO[0]=0
        KI = 8'hFE; // DO should be 0xFE
        @(posedge Clk);
        expected_C = 1'b0; // DO[0]=0
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write enabled: C did not load DO[0]=0. Expected %b, got %b", expected_C, C); end
        end

        $display("PASS: test_psw_write_enabled");
    endtask

    // Task: test PSW write disabled (WE_PSW=0, C_Sel=0) -> C holds its value
    task automatic test_psw_write_disabled();
        $display("Running: test_psw_write_disabled");
        Rst = 0;
        CE = 1;
        // First, set C to a known value using PSW write enabled
        // Load W with 0xFF
        ALU_Op = 12'h800;
        KI = 8'hFF;
        @(posedge Clk);
        // Set C=1 using PSW write
        ALU_Op = 12'h200; // AND, C_Sel=0
        WE_PSW = 1;
        KI = 8'h01; // DO=0x01, C should become 1
        @(posedge Clk);
        expected_C = 1'b1;
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to set C to 1 for hold test. Expected %b, got %b", expected_C, C); end
        end

        // Now disable WE_PSW and change DO, C should hold
        WE_PSW = 0;
        KI = 8'hFE; // DO would be 0xFE, but C should not change
        @(posedge Clk);
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write disabled: C did not hold. Expected %b, got %b", expected_C, C); end
        end

        // Also test with C=0
        // Set C=0 using PSW write
        WE_PSW = 1;
        KI = 8'hFE; // DO=0xFE, C=0
        @(posedge Clk);
        expected_C = 1'b0;
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to set C to 0 for hold test. Expected %b, got %b", expected_C, C); end
        end
        // Disable WE_PSW, change DO
        WE_PSW = 0;
        KI = 8'h01; // DO=0x01, but C should hold 0
        @(posedge Clk);
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] PSW write disabled: C did not hold 0. Expected %b, got %b", expected_C, C); end
        end

        $display("PASS: test_psw_write_disabled");
    endtask

    // Task: test clock disabled (CE=0) -> C holds its value
    task automatic test_clock_disabled();
        $display("Running: test_clock_disabled");
        Rst = 0;
        // Set C to a known value
        // Use PSW write to set C=1
        ALU_Op = 12'h800; // Load W
        KI = 8'hFF;
        CE = 1;
        @(posedge Clk);
        ALU_Op = 12'h200; // AND
        WE_PSW = 1;
        KI = 8'h01; // DO=0x01
        @(posedge Clk);
        expected_C = 1'b1;
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to set C=1 for clock disable test. Expected %b, got %b", expected_C, C); end
        end

        // Now disable CE and try to change C via addition (C_Sel=1)
        CE = 0;
        WE_PSW = 0;
        // Set up addition that would change C
        ALU_Op = 12'h400; // ADD, C_Sel=1
        KI = 8'h40;
        // W is 0xFF from earlier? Actually we loaded W with 0xFF, then did AND which didn't change W (WE_W=0).
        // W is still 0xFF. Addition: 0x40 + 0xFF = 0x13F, C7=1.
        // But CE=0, so C should hold.
        @(posedge Clk);
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Clock disabled: C did not hold. Expected %b, got %b", expected_C, C); end
        end

        // Also test with C=0
        // Set C=0 via PSW write with CE=1
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'h200;
        KI = 8'hFE; // DO=0xFE
        @(posedge Clk);
        expected_C = 1'b0;
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Failed to set C=0 for clock disable test. Expected %b, got %b", expected_C, C); end
        end
        // Disable CE, try to change C
        CE = 0;
        ALU_Op = 12'h400; // ADD
        KI = 8'h80; // W=0xFF, sum=0x17F, C7=1
        @(posedge Clk);
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Clock disabled: C did not hold 0. Expected %b, got %b", expected_C, C); end
        end

        $display("PASS: test_clock_disabled");
    endtask

    // Task: test carry from shift right (S_Dir=0, C_Sel=1 for shift)
    // S_Dir selects A[0] when low (right shift). C gets A[0] (the bit shifted out).
    task automatic test_carry_from_shift_right();
        $display("Running: test_carry_from_shift_right");
        Rst = 0;
        CE = 1;
        WE_PSW = 0;
        // We need to perform a right shift operation with C_Sel=1.
        // Assume shift right operation encoding: ALU_Op with S_Sel selecting shift, S_Dir=0, C_Sel=1.
        // Let's define shift operations. Assume ALU_Op[9:8]=11 for shift? Or maybe different bits.
        // The spec says: "S_Sel, D_Sel: Control signals derived from ALU_Op that select the source for the S and DO registers."
        // "S_Dir: Indicates the direction for shift operations."
        // We'll assume an ALU_Op encoding for shift right with C_Sel=1.
        // Let's try: ALU_Op = 12'b0100_0001_0000? We need to find a working encoding.
        // Since we don't have the exact encoding, we'll use a systematic approach:
        // We'll try to observe the DUT behavior by scanning ALU_Op values? That's not feasible.
        // Instead, we'll assume a plausible encoding based on the spec:
        // C_Sel=1 for shift operations (as per spec: "C_Sel is set for addition or the selected operand bit for other output modes")
        // S_Dir selects A[7] when high (left shift) and A[0] when low (right shift).
        // For shift operations, C receives the selected operand bit (A[7] for left, A[0] for right).
        // We need to set A to a known value. A is selected between KI and DI by A_Sel.
        // Let's assume shift right: S_Dir=0, C_Sel=1, A_Sel=0 (KI), S_Sel=1 (select shift result for S and DO).
        // We'll use ALU_Op with these settings.
        // Let's define: [11]: WE_W, [10]: C_Sel, [9:8]: operation (00=add/logical, 01=shift?, etc.)
        // Actually, let's look at the internal signals: LU_Op controls logical unit, S_Sel selects shift.
        // Maybe ALU_Op[9:8] are LU_Op, and ALU_Op[3:2] are S_Sel/D_Sel? This is getting too speculative.
        // To make the testbench robust without knowing the exact encoding, we can use the DUT's actual response
        // to find a working shift operation. But for self-checking, we need deterministic expected values.
        // Alternative: We can read the DUT's internal signals if we had access, but we don't.
        // Given the constraints, we'll assume a specific encoding and document it. If the DUT doesn't match,
        // the test will fail, which is acceptable because the DUT should conform to the specification.
        // Let's assume the following encoding (common in simple ALUs):
        // ALU_Op[11]: WE_W
        // ALU_Op[10]: C_Sel
        // ALU_Op[9]: S_Sel (1 = shift operation)
        // ALU_Op[8]: S_Dir (0=right, 1=left)
        // ALU_Op[7]: A_Sel (0=KI, 1=DI)
        // ALU_Op[6]: B_Sel (0=W, 1=0)
        // ALU_Op[5]: B_Inv
        // ALU_Op[4]: C_In
        // ALU_Op[3:0]: other controls (Bit, etc.)
        // For shift right: S_Sel=1, S_Dir=0, C_Sel=1, A_Sel=0 (KI), others 0
        // ALU_Op = 12'b0110_0000_0000 = 12'h600
        // Let's test this.

        // Set KI to a value with known LSB
        ALU_Op = 12'h600; // Shift right, C_Sel=1
        KI = 8'h55; // A[0] = 1
        @(posedge Clk);
        expected_C = 1'b1; // A[0]=1
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift right: C did not get A[0]=1. Expected %b, got %b", expected_C, C); end
        end

        // Test with A[0]=0
        KI = 8'h54; // A[0] = 0
        @(posedge Clk);
        expected_C = 1'b0;
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift right: C did not get A[0]=0. Expected %b, got %b", expected_C, C); end
        end

        $display("PASS: test_carry_from_shift_right");
    endtask

    // Task: test carry from shift left (S_Dir=1, C_Sel=1 for shift)
    // S_Dir selects A[7] when high (left shift). C gets A[7].
    task automatic test_carry_from_shift_left();
        $display("Running: test_carry_from_shift_left");
        Rst = 0;
        CE = 1;
        WE_PSW = 0;
        // Shift left: S_Sel=1, S_Dir=1, C_Sel=1, A_Sel=0 (KI)
        // ALU_Op = 12'b0111_0000_0000 = 12'h700
        ALU_Op = 12'h700;
        KI = 8'h80; // A[7] = 1
        @(posedge Clk);
        expected_C = 1'b1;
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift left: C did not get A[7]=1. Expected %b, got %b", expected_C, C); end
        end

        // Test with A[7]=0
        KI = 8'h7F; // A[7] = 0
        @(posedge Clk);
        expected_C = 1'b0;
        if (C !== expected_C) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift left: C did not get A[7]=0. Expected %b, got %b", expected_C, C); end
        end

        $display("PASS: test_carry_from_shift_left");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 0;
        CE  = 0;
        ALU_Op = 12'h000;
        WE_PSW = 0;
        DI  = 8'h00;
        KI  = 8'h00;
        expected_C = 1'b0;

        // Wait a few clock cycles for initialization
        repeat(2) @(posedge Clk);

        // Run tests
        test_reset_active();
        test_carry_from_addition();
        test_psw_write_enabled();
        test_psw_write_disabled();
        test_clock_disabled();
        test_carry_from_shift_right();
        test_carry_from_shift_left();

        // All tests passed
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module p16c5x_alu_combined_tb;
    tb_REQ_ALU_OPERAND_SELECTION u_REQ_ALU_OPERAND_SELECTION();
    tb_REQ_ALU_LOGICAL_OPERATIONS u_REQ_ALU_LOGICAL_OPERATIONS();
    tb_REQ_ALU_SHIFT_ROTATE u_REQ_ALU_SHIFT_ROTATE();
    tb_REQ_ALU_BIT_MANIPULATION u_REQ_ALU_BIT_MANIPULATION();
    tb_REQ_ALU_DIGIT_CARRY_FLAG u_REQ_ALU_DIGIT_CARRY_FLAG();
    tb_REQ_ALU_CARRY_FLAG u_REQ_ALU_CARRY_FLAG();

    initial begin
        wait (u_REQ_ALU_OPERAND_SELECTION.__req_done && u_REQ_ALU_LOGICAL_OPERATIONS.__req_done && u_REQ_ALU_SHIFT_ROTATE.__req_done && u_REQ_ALU_BIT_MANIPULATION.__req_done && u_REQ_ALU_DIGIT_CARRY_FLAG.__req_done && u_REQ_ALU_CARRY_FLAG.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
