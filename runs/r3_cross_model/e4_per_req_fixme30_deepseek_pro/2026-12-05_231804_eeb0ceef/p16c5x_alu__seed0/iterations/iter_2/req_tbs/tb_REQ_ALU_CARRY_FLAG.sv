module tb_REQ_ALU_CARRY_FLAG;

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

    // Expected value tracking
    reg expected_C;

    // Task: apply reset properly and check C is cleared
    task automatic check_reset_active();
        begin
            // Assert reset with setup time before clock edge
            Rst    = 1'b1;
            CE     = 1'b0;
            WE_PSW = 1'b0;
            ALU_Op = 12'h000;
            DI     = 8'h00;
            KI     = 8'h00;
            // Wait for clock edge where reset is sampled
            @(posedge Clk);
            // Hold reset through the edge
            #1;
            // Deassert reset after hold time
            Rst    = 1'b0;
            // Wait for next clock edge where reset deassertion is sampled
            @(posedge Clk);
            #1; // small delay to allow output to settle
            if (C !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset did not clear C. Expected 0, got %b", C);
            end
            expected_C = 1'b0;
        end
    endtask

    // Task: apply a clock cycle with given control signals and data
    task automatic apply_cycle(
        input        ce_val,
        input        we_psw_val,
        input [11:0] alu_op_val,
        input [7:0]  di_val,
        input [7:0]  ki_val
    );
        begin
            // Drive inputs away from clock edge
            @(negedge Clk);
            CE     = ce_val;
            WE_PSW = we_psw_val;
            ALU_Op = alu_op_val;
            DI     = di_val;
            KI     = ki_val;
            @(posedge Clk);
            #1;
        end
    endtask

    // Task: check C against expected value
    task automatic check_c(
        input string scenario
    );
        begin
            if (C !== expected_C) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] %s: C mismatch. Expected %b, got %b", scenario, expected_C, C);
            end
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================
    initial begin
        // Initialize all regs at time 0
        Clk     = 1'b0;
        Rst     = 1'b1;
        CE      = 1'b0;
        WE_PSW  = 1'b0;
        ALU_Op  = 12'h000;
        DI      = 8'h00;
        KI      = 8'h00;
        expected_C = 1'b0;

        // Apply reset and verify C clears
        check_reset_active();

        // ---------------------------------------------------------------
        // Scenario: carry_from_addition
        // C_Sel=1, addition operation, C should get C7 (carry out of bit 7)
        //
        // ALU_Op encoding (inferred from specification behavior):
        //   [11]    = C_Sel
        //   [10]    = S_Dir
        //   [9:8]   = Op_Sel (00=ADD, 01=AND, 10=OR, 11=XOR)
        //   [7]     = B_Inv
        //   [6]     = C_In
        //   [5]     = A_Sel (0=KI, 1=DI)
        //   [4]     = B_Sel (0=W, 1=0)
        //   [3]     = WE_W
        //   [1:0]   = D_Sel (00=ALU result V, 01=S, 10=U)
        //
        // We verify this encoding by checking DO results.
        // ---------------------------------------------------------------

        // Test addition without carry: KI=0x55, B=0, C_In=0 -> DO=0x55, C7=0
        apply_cycle(1'b1, 1'b0, 12'b1000_0000_0000, 8'h00, 8'h55);
        if (DO !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Addition encoding mismatch. Expected DO=55, got %h", DO);
        end
        expected_C = 1'b0;
        check_c("carry_from_addition_no_carry");

        // Test addition with carry out: KI=0xFF, B=0, C_In=1 -> 0xFF+0+1=0x100, DO=0x00, C7=1
        apply_cycle(1'b1, 1'b0, 12'b1000_0100_0000, 8'h00, 8'hFF);
        if (DO !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Addition with carry encoding mismatch. Expected DO=00, got %h", DO);
        end
        expected_C = 1'b1;
        check_c("carry_from_addition_with_carry");

        // Test addition with A[7]=1, B[7]=0, C_In=0 -> no carry out of bit 7
        // KI=0x80, B=0 -> 0x80+0=0x80, C7=0
        apply_cycle(1'b1, 1'b0, 12'b1000_0000_0000, 8'h00, 8'h80);
        expected_C = 1'b0;
        check_c("carry_from_addition_bit7_no_carry");

        // Test addition with A[7]=1, B[7]=1, C_In=0 -> carry out of bit 7
        // Need B=0x80. Set W to 0x80 first.
        // Use OR with B=0 to write KI to W: Op_Sel=10 (OR), B_Sel=1 (0), WE_W=1
        apply_cycle(1'b1, 1'b0, 12'b0010_0100_1000, 8'h00, 8'h80);
        if (W !== 8'h80) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] W write failed. Expected 80, got %h", W);
        end

        // Now addition: A=KI=0x80, B=W=0x80, B_Inv=0, C_In=0 -> 0x80+0x80=0x100, C7=1
        // A_Sel=0 (KI), B_Sel=0 (W)
        apply_cycle(1'b1, 1'b0, 12'b1000_0000_0000, 8'h00, 8'h80);
        expected_C = 1'b1;
        check_c("carry_from_addition_both_bit7_set");

        // ---------------------------------------------------------------
        // Scenario: psw_write_enabled
        // C_Sel=0, WE_PSW=1 -> C gets DO[0]
        // ---------------------------------------------------------------
        // Produce DO with LSB=1: KI=0x01, B=0 -> DO=0x01
        apply_cycle(1'b1, 1'b1, 12'b0000_0000_0000, 8'h00, 8'h01);
        expected_C = 1'b1;
        check_c("psw_write_enabled_DO_lsb_1");

        // Produce DO with LSB=0: KI=0x02, B=0 -> DO=0x02
        apply_cycle(1'b1, 1'b1, 12'b0000_0000_0000, 8'h00, 8'h02);
        expected_C = 1'b0;
        check_c("psw_write_enabled_DO_lsb_0");

        // ---------------------------------------------------------------
        // Scenario: psw_write_disabled
        // C_Sel=0, WE_PSW=0 -> C holds previous value
        // ---------------------------------------------------------------
        // First set C to 1 via psw_write_enabled
        apply_cycle(1'b1, 1'b1, 12'b0000_0000_0000, 8'h00, 8'h01);
        expected_C = 1'b1;
        check_c("psw_write_disabled_setup");

        // Now disable WE_PSW, C should hold 1 even though DO[0]=0
        apply_cycle(1'b1, 1'b0, 12'b0000_0000_0000, 8'h00, 8'h02);
        expected_C = 1'b1;
        check_c("psw_write_disabled_hold");

        // ---------------------------------------------------------------
        // Scenario: clock_disabled
        // CE=0 -> C holds previous value
        // ---------------------------------------------------------------
        // First set C to 0
        apply_cycle(1'b1, 1'b1, 12'b0000_0000_0000, 8'h00, 8'h02);
        expected_C = 1'b0;
        check_c("clock_disabled_setup");

        // Now disable CE, try to change C via WE_PSW with DO[0]=1
        apply_cycle(1'b0, 1'b1, 12'b0000_0000_0000, 8'h00, 8'h01);
        expected_C = 1'b0;
        check_c("clock_disabled_hold");

        // Also test that CE=0 prevents C update from C_Sel=1 addition
        apply_cycle(1'b0, 1'b0, 12'b1000_0100_0000, 8'h00, 8'hFF);
        expected_C = 1'b0;
        check_c("clock_disabled_hold_carry");

        // ---------------------------------------------------------------
        // Scenario: carry_from_shift_right
        // C_Sel=1, S_Dir=0 (right shift) -> C gets A[0]
        // D_Sel=01 selects S (shift result)
        // ---------------------------------------------------------------
        // Test with A[0]=1: KI=0x55 (bit0=1)
        apply_cycle(1'b1, 1'b0, 12'b1000_0000_0001, 8'h00, 8'h55);
        // Right shift of 0x55 = 0x2A, bit0 shifted out to C
        if (DO !== 8'h2A) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift right encoding mismatch. Expected DO=2A, got %h", DO);
        end
        expected_C = 1'b1;
        check_c("carry_from_shift_right_bit_1");

        // Test with A[0]=0: KI=0xAA (bit0=0)
        apply_cycle(1'b1, 1'b0, 12'b1000_0000_0001, 8'h00, 8'hAA);
        if (DO !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift right encoding mismatch. Expected DO=55, got %h", DO);
        end
        expected_C = 1'b0;
        check_c("carry_from_shift_right_bit_0");

        // ---------------------------------------------------------------
        // Scenario: carry_from_shift_left
        // C_Sel=1, S_Dir=1 (left shift) -> C gets A[7]
        // D_Sel=01 selects S (shift result)
        // ---------------------------------------------------------------
        // Test with A[7]=1: KI=0x80 (bit7=1)
        apply_cycle(1'b1, 1'b0, 12'b1100_0000_0001, 8'h00, 8'h80);
        // Left shift of 0x80 = 0x00, bit7 shifted out to C
        if (DO !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift left encoding mismatch. Expected DO=00, got %h", DO);
        end
        expected_C = 1'b1;
        check_c("carry_from_shift_left_bit_1");

        // Test with A[7]=0: KI=0x7F (bit7=0)
        apply_cycle(1'b1, 1'b0, 12'b1100_0000_0001, 8'h00, 8'h7F);
        if (DO !== 8'hFE) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Shift left encoding mismatch. Expected DO=FE, got %h", DO);
        end
        expected_C = 1'b0;
        check_c("carry_from_shift_left_bit_0");

        // ---------------------------------------------------------------
        // Additional corner case: reset clears C after operations
        // ---------------------------------------------------------------
        check_reset_active();

        // ---------------------------------------------------------------
        // Additional corner case: C_Sel=0, WE_PSW=0 holds C when DO changes
        // ---------------------------------------------------------------
        // Set C to 1 first
        apply_cycle(1'b1, 1'b1, 12'b0000_0000_0000, 8'h00, 8'h01);
        expected_C = 1'b1;
        check_c("hold_corner_setup");

        // Change DO but keep WE_PSW=0, C_Sel=0
        apply_cycle(1'b1, 1'b0, 12'b0000_0000_0000, 8'h00, 8'h00);
        expected_C = 1'b1;
        check_c("psw_write_disabled_hold_2");

        // All tests passed
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        $finish;
    end

endmodule
