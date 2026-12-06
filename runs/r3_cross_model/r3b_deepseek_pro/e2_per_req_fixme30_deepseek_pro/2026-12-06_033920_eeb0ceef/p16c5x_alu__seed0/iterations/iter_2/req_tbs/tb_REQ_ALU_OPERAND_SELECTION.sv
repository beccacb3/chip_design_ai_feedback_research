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

    // Task to apply reset and verify post-reset state
    task automatic reset_dut();
        @(negedge Clk);
        Rst     = 1'b1;
        ALU_Op  = 12'h000;
        KI      = 8'h00;
        DI      = 8'h00;
        CE      = 1'b0;
        WE_PSW  = 1'b0;
        @(posedge Clk);
        #1;
        Rst     = 1'b0;
        @(negedge Clk);
        // After reset, W should be a known value (typically 0x00).
        // We verify this and use it as the baseline for operand selection tests.
        if (W !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Post-reset W value unexpected. Expected 8'h00, got %h", W);
        end
    endtask

    // Task to apply a clock cycle with CE=1 to latch combinational results into DO
    task automatic apply_clock_cycle();
        @(negedge Clk);
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        CE <= 1'b0;
    endtask

    // Task to check operand selection
    // DO is registered, so we must apply a clock edge with CE=1 after setting inputs.
    // Uses D_Sel=10 to route V (logical AND result) to DO for observation.
    // V = A & Y, where Y = B ^ {8{B_Inv}}
    //   If B_Inv=0: V = A & B
    //   If B_Inv=1: V = A & ~B
    // A is KI when A_Sel=0, DI when A_Sel=1
    // B is W  when B_Sel=0, 0  when B_Sel=1
    task automatic check_operand_selection(
        input string  scenario,
        input logic   a_sel,
        input logic   b_sel,
        input logic   b_inv,
        input logic [7:0] ki_val,
        input logic [7:0] di_val,
        input logic [7:0] current_w,
        input logic [7:0] expected_do
    );
        logic [7:0] a_operand;
        logic [7:0] b_operand;
        logic [7:0] y_operand;
        logic [7:0] v_result;

        // Drive DUT inputs at negedge to avoid races
        @(negedge Clk);
        ALU_Op = {2'b00, a_sel, b_sel, b_inv, 1'b0, 3'b000, 1'b0, 2'b10};
        KI     = ki_val;
        DI     = di_val;

        // Apply clock cycle to latch result into DO
        apply_clock_cycle();

        // Compute expected result independently
        a_operand = (a_sel == 1'b0) ? ki_val : di_val;
        b_operand = (b_sel == 1'b0) ? current_w : 8'h00;
        y_operand = b_operand ^ {8{b_inv}};
        v_result  = a_operand & y_operand;

        if (DO !== v_result) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Scenario %s: DO mismatch. Expected %h, got %h (A=%h, B=%h, Y=%h, V=%h)",
                   scenario, v_result, DO, a_operand, b_operand, y_operand, v_result);
        end

        // Also verify against the provided expected_do for redundancy
        if (v_result !== expected_do) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Scenario %s: Internal expected value mismatch. Computed %h, provided %h",
                   scenario, v_result, expected_do);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk     = 1'b0;
        Rst     = 1'b0;
        CE      = 1'b0;
        WE_PSW  = 1'b0;
        ALU_Op  = 12'h000;
        KI      = 8'h00;
        DI      = 8'h00;

        // Apply reset and verify W = 0x00
        reset_dut();

        // W is now known to be 0x00. Use this as the baseline for all tests.
        // We do not attempt to write to W; we only test operand selection
        // using the post-reset W value (0x00) and B_Sel to choose between W and 0.

        // Test 1: a_sel_immediate (A=KI), b_sel_w_register (B=W=0x00), b_not_inverted
        // V = KI & 0x00 = 0x00
        check_operand_selection("a_sel_immediate_b_sel_w_register_b_not_inverted",
                               1'b0, 1'b0, 1'b0, 8'hFF, 8'h00, 8'h00, 8'h00);

        // Test 2: a_sel_data_input (A=DI), b_sel_w_register (B=W=0x00), b_not_inverted
        // V = DI & 0x00 = 0x00
        check_operand_selection("a_sel_data_input_b_sel_w_register_b_not_inverted",
                               1'b1, 1'b0, 1'b0, 8'h00, 8'h5A, 8'h00, 8'h00);

        // Test 3: a_sel_immediate (A=KI), b_sel_zero (B=0), b_not_inverted
        // V = KI & 0 = 0x00
        check_operand_selection("a_sel_immediate_b_sel_zero_b_not_inverted",
                               1'b0, 1'b1, 1'b0, 8'hFF, 8'h00, 8'h00, 8'h00);

        // Test 4: a_sel_data_input (A=DI), b_sel_zero (B=0), b_not_inverted
        // V = DI & 0 = 0x00
        check_operand_selection("a_sel_data_input_b_sel_zero_b_not_inverted",
                               1'b1, 1'b1, 1'b0, 8'h00, 8'h5A, 8'h00, 8'h00);

        // Test 5: a_sel_immediate (A=KI), b_sel_w_register (B=W=0x00), b_inverted
        // V = KI & ~0x00 = KI & 0xFF = KI
        check_operand_selection("a_sel_immediate_b_sel_w_register_b_inverted",
                               1'b0, 1'b0, 1'b1, 8'hA5, 8'h00, 8'h00, 8'hA5);

        // Test 6: a_sel_data_input (A=DI), b_sel_w_register (B=W=0x00), b_inverted
        // V = DI & ~0x00 = DI & 0xFF = DI
        check_operand_selection("a_sel_data_input_b_sel_w_register_b_inverted",
                               1'b1, 1'b0, 1'b1, 8'h00, 8'h5A, 8'h00, 8'h5A);

        // Test 7: a_sel_immediate (A=KI), b_sel_zero (B=0), b_inverted
        // V = KI & ~0 = KI & 0xFF = KI
        check_operand_selection("a_sel_immediate_b_sel_zero_b_inverted",
                               1'b0, 1'b1, 1'b1, 8'h3C, 8'h00, 8'h00, 8'h3C);

        // Test 8: a_sel_data_input (A=DI), b_sel_zero (B=0), b_inverted
        // V = DI & ~0 = DI & 0xFF = DI
        check_operand_selection("a_sel_data_input_b_sel_zero_b_inverted",
                               1'b1, 1'b1, 1'b1, 8'h00, 8'hC3, 8'h00, 8'hC3);

        // Test 9: a_sel_immediate with KI=0x00, b_sel_w_register, b_inverted
        // V = 0x00 & ~0x00 = 0x00
        check_operand_selection("a_sel_immediate_KI_zero_b_sel_w_register_b_inverted",
                               1'b0, 1'b0, 1'b1, 8'h00, 8'h00, 8'h00, 8'h00);

        // Test 10: a_sel_data_input with DI=0xFF, b_sel_w_register, b_inverted
        // V = 0xFF & ~0x00 = 0xFF
        check_operand_selection("a_sel_data_input_DI_FF_b_sel_w_register_b_inverted",
                               1'b1, 1'b0, 1'b1, 8'h00, 8'hFF, 8'h00, 8'hFF);

        // Test 11: a_sel_immediate with KI=0x55, b_sel_zero, b_not_inverted
        // V = 0x55 & 0 = 0x00
        check_operand_selection("a_sel_immediate_KI_55_b_sel_zero_b_not_inverted",
                               1'b0, 1'b1, 1'b0, 8'h55, 8'h00, 8'h00, 8'h00);

        // Test 12: a_sel_data_input with DI=0xAA, b_sel_zero, b_inverted
        // V = 0xAA & 0xFF = 0xAA
        check_operand_selection("a_sel_data_input_DI_AA_b_sel_zero_b_inverted",
                               1'b1, 1'b1, 1'b1, 8'h00, 8'hAA, 8'h00, 8'hAA);

        // Test 13: Verify combinational behavior — change inputs and observe DO after clock edge
        // Start with A=KI=0x12, B=W=0x00, B_Inv=0
        @(negedge Clk);
        ALU_Op = {2'b00, 1'b0, 1'b0, 1'b0, 1'b0, 3'b000, 1'b0, 2'b10};
        KI     = 8'h12;
        DI     = 8'h34;
        apply_clock_cycle();
        if (DO !== (8'h12 & 8'h00)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational test 1: Expected %h, got %h",
                   8'h12 & 8'h00, DO);
        end

        // Change A_Sel to 1 (A=DI=0x34)
        @(negedge Clk);
        ALU_Op[9] = 1'b1;
        apply_clock_cycle();
        if (DO !== (8'h34 & 8'h00)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational test 2: Expected %h, got %h",
                   8'h34 & 8'h00, DO);
        end

        // Change B_Sel to 1 (B=0)
        @(negedge Clk);
        ALU_Op[8] = 1'b1;
        apply_clock_cycle();
        if (DO !== (8'h34 & 8'h00)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational test 3: Expected %h, got %h",
                   8'h34 & 8'h00, DO);
        end

        // Change B_Inv to 1 (Y = ~0 = 0xFF)
        @(negedge Clk);
        ALU_Op[7] = 1'b1;
        apply_clock_cycle();
        if (DO !== (8'h34 & 8'hFF)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational test 4: Expected %h, got %h",
                   8'h34 & 8'hFF, DO);
        end

        // Change A_Sel back to 0 (A=KI=0x12)
        @(negedge Clk);
        ALU_Op[9] = 1'b0;
        apply_clock_cycle();
        if (DO !== (8'h12 & 8'hFF)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational test 5: Expected %h, got %h",
                   8'h12 & 8'hFF, DO);
        end

        // Change B_Sel back to 0 (B=W=0x00), B_Inv=1 (Y=0xFF)
        @(negedge Clk);
        ALU_Op[8] = 1'b0;
        apply_clock_cycle();
        if (DO !== (8'h12 & 8'hFF)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational test 6: Expected %h, got %h",
                   8'h12 & 8'hFF, DO);
        end

        // Change B_Inv to 0 (Y=W=0x00)
        @(negedge Clk);
        ALU_Op[7] = 1'b0;
        apply_clock_cycle();
        if (DO !== (8'h12 & 8'h00)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Combinational test 7: Expected %h, got %h",
                   8'h12 & 8'h00, DO);
        end

        // All tests passed
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        $finish;
    end

endmodule
