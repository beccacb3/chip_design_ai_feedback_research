module tb_REQ_ALU_DIGIT_CARRY_FLAG;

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

    // Helper task: apply reset with proper duration
    task automatic apply_reset();
        Rst    = 1'b1;
        CE     = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI     = 8'h00;
        KI     = 8'h00;
        // Hold reset for 3 clock cycles to ensure proper propagation
        repeat (3) @(posedge Clk);
        Rst    = 1'b0;
        // Wait one additional cycle after deassertion for registers to settle
        @(posedge Clk);
        expected_DC = 1'b0;
    endtask

    // Helper task: check DC value
    task automatic check_DC(input string scenario);
        if (DC !== expected_DC) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] %s - DC mismatch. Expected %b, got %b",
                   scenario, expected_DC, DC);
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
        logic [4:0] sum_lower;

        // A_Sel = ALU_Op[11]: 0 -> KI, 1 -> DI
        A_val = alu_op[11] ? di : ki;

        // B_Sel = ALU_Op[10]: 0 -> 0, 1 -> W
        B_val = alu_op[10] ? w_reg : 8'h00;

        // B_Inv = ALU_Op[9]
        Y_val = alu_op[9] ? ~B_val : B_val;

        // C_In = ALU_Op[8]
        C_In = alu_op[8];

        // Lower nibble addition with carry in (use 5-bit to capture carry)
        sum_lower = {1'b0, A_val[3:0]} + {1'b0, Y_val[3:0]} + {4'b0, C_In};

        // C3 is the carry out of bit 3 (i.e., bit 4 of the sum)
        return sum_lower[4];
    endfunction

    // Helper task: write a known value to W register
    // Uses ALU_Op that passes KI through to W with WE_W enabled
    // ALU_Op[7:6] = 2'b11 enables WE_W
    // ALU_Op[11] = 0 selects KI as A
    // ALU_Op[3:2] = 2'b00 selects A as DO source (D_Sel=0)
    // This writes KI to both DO and W
    task automatic write_W(
        input logic [7:0] value
    );
        // ALU_Op = 12'h0C0: A_Sel=0(KI), B_Sel=0(0), B_Inv=0, C_In=0,
        //   WE_W=1 (bits[7:6]=2'b11), DC_Sel=0, Z_Sel=0, D_Sel=0, S_Sel=0
        drive_and_pulse(1'b1, 12'h0C0, 1'b0, 8'h00, value);
    endtask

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

            // First, write a known value to W using verified write_W task
            write_W(8'hA5);

            // Verify W was written correctly by reading it back indirectly
            // Use an operation that passes W to DO (D_Sel=1 selects W)
            // ALU_Op = 12'h004: A_Sel=0, B_Sel=0, B_Inv=0, C_In=0,
            //   WE_W=0, DC_Sel=0, Z_Sel=0, D_Sel=1 (bits[3:2]=2'b01), S_Sel=0
            drive_and_pulse(1'b1, 12'h004, 1'b0, 8'h00, 8'h00);
            if (DO !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] W register write verification failed. Expected 8'hA5, got %h", DO);
            end

            // Test digit_carry_selected with C3=1
            // ALU_Op = 12'h4C0: A_Sel=0(KI), B_Sel=1(W), B_Inv=0, C_In=0,
            //   WE_W=0, DC_Sel=1 (bits[5:4]=2'b11), D_Sel=0, S_Sel=0
            // A=KI=8'h0F, B=W=8'hA5, lower nibble: 0xF + 0x5 = 0x14, C3=1
            c3_val = compute_C3(12'h4C0, 8'h00, 8'h0F, 8'hA5);
            expected_DC = c3_val;
            drive_and_pulse(1'b1, 12'h4C0, 1'b0, 8'h00, 8'h0F);
            check_DC("digit_carry_selected_C3_1");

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
            // Use ALU_Op = 12'h00C: A_Sel=0(KI), B_Sel=0(0), B_Inv=0, C_In=0,
            //   WE_W=0, DC_Sel=0, Z_Sel=0, D_Sel=3 (bits[3:2]=2'b11), S_Sel=0
            // This should pass KI to DO

            // Test 1: DO[1]=1 (KI=0x02)
            drive_and_pulse(1'b1, 12'h00C, 1'b0, 8'h00, 8'h02);
            // Now enable WE_PSW with DC_Sel=0
            expected_DC = DO[1];
            drive_and_pulse(1'b1, 12'h000, 1'b1, 8'h00, 8'h00);
            check_DC("psw_write_enabled_DO1_1");

            // Test 2: DO[1]=0 (KI=0x00)
            drive_and_pulse(1'b1, 12'h00C, 1'b0, 8'h00, 8'h00);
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
            write_W(8'hA5);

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
            drive_and_pulse(1'b1, 12'h00C, 1'b0, 8'h00, 8'h00);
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
            // Need to ensure W is still 0xA5 (it should be from earlier)
            write_W(8'hA5);
            expected_DC = 1'b1; // C3 from 0x0F + 0xA5 lower nibble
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
            write_W(8'hA5);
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
            write_W(8'hA5);
            expected_DC = 1'b1;
            drive_and_pulse(1'b1, 12'h4C0, 1'b0, 8'h00, 8'h0F);
            check_DC("reset_corner_setup");

            // Apply reset with CE high
            Rst <= 1'b1;
            CE  <= 1'b1;
            repeat (3) @(posedge Clk);
            Rst <= 1'b0;
            @(posedge Clk);
            expected_DC = 1'b0;
            check_DC("reset_with_ce_high");

            // Verify DC remains 0 after reset
            @(posedge Clk);
            check_DC("reset_with_ce_high_after");
        end

        // Corner case: DC_Sel with various C3 values
        begin
            // W = 0xA5
            write_W(8'hA5);

            // C3=1: 0x0F + 0x05 = 0x14
            expected_DC = 1'b1;
            drive_and_pulse(1'b1, 12'h4C0, 1'b0, 8'h00, 8'h0F);
            check_DC("c3_variation_1");

            // C3=0: 0x00 + 0x05 = 0x05
            expected_DC = 1'b0;
            drive_and_pulse(1'b1, 12'h4C0, 1'b0, 8'h00, 8'h00);
            check_DC("c3_variation_0");

            // C3=1: 0x0B + 0x05 = 0x10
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

            // DO[1]=1 (KI=0x02)
            drive_and_pulse(1'b1, 12'h00C, 1'b0, 8'h00, 8'h02);
            expected_DC = 1'b1;
            drive_and_pulse(1'b1, 12'h000, 1'b1, 8'h00, 8'h00);
            check_DC("we_psw_do1_1");

            // DO[1]=0 (KI=0x01)
            drive_and_pulse(1'b1, 12'h00C, 1'b0, 8'h00, 8'h01);
            expected_DC = 1'b0;
            drive_and_pulse(1'b1, 12'h000, 1'b1, 8'h00, 8'h00);
            check_DC("we_psw_do1_0");

            // DO[1]=1 again (KI=0x06)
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

            // CE high, change DC (need W to be set first)
            write_W(8'hA5);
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
        $finish;
    end

endmodule
