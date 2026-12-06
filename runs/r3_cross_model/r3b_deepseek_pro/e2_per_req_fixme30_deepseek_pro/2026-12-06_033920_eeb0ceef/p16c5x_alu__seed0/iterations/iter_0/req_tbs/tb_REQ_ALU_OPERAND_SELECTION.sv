module tb_REQ_ALU_OPERAND_SELECTION;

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
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Scenario %s: DO mismatch. Expected %h, got %h",
                   scenario, expected_do, DO);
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
                                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Cannot set W register. Testbench needs to know WE_W encoding.");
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
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational update failed for A=KI, B=W, B_Inv=0. Expected %h, got %h",
                   8'h12 & 8'hFF, DO);
        end

        // Change A_Sel to 1 (A=DI)
        ALU_Op[9] = 1'b1;
        #1;
        if (DO !== (8'h34 & 8'hFF)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational update failed for A=DI, B=W, B_Inv=0. Expected %h, got %h",
                   8'h34 & 8'hFF, DO);
        end

        // Change B_Sel to 1 (B=0)
        ALU_Op[8] = 1'b1;
        #1;
        if (DO !== (8'h34 & 8'h00)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational update failed for A=DI, B=0, B_Inv=0. Expected %h, got %h",
                   8'h34 & 8'h00, DO);
        end

        // Change B_Inv to 1
        ALU_Op[7] = 1'b1;
        #1;
        if (DO !== (8'h34 & 8'hFF)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational update failed for A=DI, B=0, B_Inv=1. Expected %h, got %h",
                   8'h34 & 8'hFF, DO);
        end

        // Change A_Sel back to 0 (A=KI)
        ALU_Op[9] = 1'b0;
        #1;
        if (DO !== (8'h12 & 8'hFF)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational update failed for A=KI, B=0, B_Inv=1. Expected %h, got %h",
                   8'h12 & 8'hFF, DO);
        end

        // All tests passed
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        $finish;
    end

endmodule
