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

    // Expected DC value tracker
    logic expected_dc;

    // Task to apply reset and verify DC clears
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI  <= 8'h00;
        KI  <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        // Check DC cleared by reset
        if (DC !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not cleared after reset. Expected 0, got %b", DC);
        end
        expected_dc = 1'b0;
        Rst <= 1'b0;
        @(negedge Clk);
    endtask

    // Task to drive inputs and wait one full clock cycle, then check DC
    task automatic drive_and_check(
        input logic        ce_val,
        input logic [11:0] alu_op_val,
        input logic        we_psw_val,
        input logic [7:0]  di_val,
        input logic [7:0]  ki_val,
        input logic        exp_dc
    );
        CE     <= ce_val;
        ALU_Op <= alu_op_val;
        WE_PSW <= we_psw_val;
        DI     <= di_val;
        KI     <= ki_val;
        @(posedge Clk);
        @(negedge Clk); // sample after edge
        if (DC !== exp_dc) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC mismatch. Expected %b, got %b (CE=%b ALU_Op=%h WE_PSW=%b DI=%h KI=%h)",
                   exp_dc, DC, ce_val, alu_op_val, we_psw_val, di_val, ki_val);
        end
        expected_dc = exp_dc;
    endtask

    // Task to discover an ALU_Op that makes DO = KI (D_Sel=0 path)
    // We probe DO after driving and return the first working opcode.
    // This avoids hardcoding unknown encodings.
    task automatic discover_do_equals_ki_op(
        output logic [11:0] found_op
    );
        logic [11:0] test_op;
        logic        found;
        found = 1'b0;
        found_op = 12'h000;

        // Try common patterns: many ALUs use low bits for D_Sel
        // Try ALU_Op where D_Sel likely selects KI (often 2'b00 or specific encoding)
        // We'll try a range of opcodes with various bit patterns
        for (int i = 0; i < 16; i++) begin
            test_op = {8'h00, i[3:0]};  // vary low 4 bits
            // Drive with CE=1, WE_PSW=0, unique KI
            CE     <= 1'b1;
            ALU_Op <= test_op;
            WE_PSW <= 1'b0;
            DI     <= 8'h00;
            KI     <= 8'hA5;  // distinctive pattern
            @(posedge Clk);
            @(negedge Clk);
            if (DO === 8'hA5) begin
                found_op = test_op;
                found = 1'b1;
                break;
            end
        end

        if (!found) begin
            // Try with different high bits
            for (int i = 0; i < 64; i++) begin
                test_op = {i[5:0], 6'h00};
                CE     <= 1'b1;
                ALU_Op <= test_op;
                WE_PSW <= 1'b0;
                DI     <= 8'h00;
                KI     <= 8'hA5;
                @(posedge Clk);
                @(negedge Clk);
                if (DO === 8'hA5) begin
                    found_op = test_op;
                    found = 1'b1;
                    break;
                end
            end
        end

        if (!found) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Cannot find ALU_Op that makes DO=KI. Cannot proceed with DC tests.");
        end
    endtask

    // Task to discover an ALU_Op that writes W (WE_W=1)
    task automatic discover_write_w_op(
        output logic [11:0] found_op
    );
        logic [11:0] test_op;
        logic        found;
        found = 1'b0;
        found_op = 12'h000;

        // First, ensure W has a known value different from our test value
        // We'll try to write 0x5A to W
        for (int i = 0; i < 256; i++) begin
            test_op = i[11:0];
            CE     <= 1'b1;
            ALU_Op <= test_op;
            WE_PSW <= 1'b0;
            DI     <= 8'h00;
            KI     <= 8'h5A;
            @(posedge Clk);
            @(negedge Clk);
            if (W === 8'h5A) begin
                found_op = test_op;
                found = 1'b1;
                break;
            end
        end

        if (!found) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Cannot find ALU_Op that writes W. Cannot proceed with DC tests.");
        end
    endtask

    // Main test sequence
    initial begin
        // Local variables
        logic [11:0] op_do_ki;     // ALU_Op that makes DO = KI
        logic [11:0] op_write_w;   // ALU_Op that writes W
        logic [11:0] op_add;       // ALU_Op for addition (DC_Sel=1, A=KI, B=W, no inv, C_In=0)
        logic [7:0]  w_value;      // tracked W value

        // Initialize
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI  = 8'h00;
        KI  = 8'h00;
        expected_dc = 1'b0;

        // Apply reset
        apply_reset();

        // Discover required opcodes
        discover_do_equals_ki_op(op_do_ki);
        $display("Found DO=KI opcode: %h", op_do_ki);

        discover_write_w_op(op_write_w);
        $display("Found write-W opcode: %h", op_write_w);

        // Build addition opcode: DC_Sel=1 (ALU_Op[5:4]=11), A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0, C_In=0
        // We need to find the exact bit positions for A_Sel, B_Sel, B_Inv, C_In.
        // From spec: A_Sel, B_Sel, B_Inv, C_In are in ALU_Op[11:6].
        // We'll try a systematic approach: set ALU_Op[5:4]=2'b11 for DC_Sel,
        // and sweep ALU_Op[11:6] and ALU_Op[3:0] to find an opcode that performs
        // addition (A + Y + C_In) with A=KI, Y=W, C_In=0.
        // We'll verify by checking DO = KI + W when C_In=0.
        begin
            logic found_add;
            found_add = 1'b0;
            op_add = 12'h000;

            // First write a known W value
            w_value = 8'h05;
            CE     <= 1'b1;
            ALU_Op <= op_write_w;
            WE_PSW <= 1'b0;
            DI     <= 8'h00;
            KI     <= w_value;
            @(posedge Clk);
            @(negedge Clk);
            if (W !== w_value) begin
                $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Failed to write W with discovered opcode. W=%h, expected %h", W, w_value);
            end

            // Sweep to find addition opcode
            for (int hi = 0; hi < 64; hi++) begin
                for (int lo = 0; lo < 16; lo++) begin
                    op_add = {hi[5:0], 2'b11, lo[3:0]};  // DC_Sel=1
                    CE     <= 1'b1;
                    ALU_Op <= op_add;
                    WE_PSW <= 1'b0;
                    DI     <= 8'h00;
                    KI     <= 8'h03;  // 3 + 5 = 8
                    @(posedge Clk);
                    @(negedge Clk);
                    if (DO === 8'h08) begin
                        found_add = 1'b1;
                        break;
                    end
                end
                if (found_add) break;
            end

            if (!found_add) begin
                $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Cannot find addition opcode with DC_Sel=1. Cannot proceed.");
            end
            $display("Found addition opcode (DC_Sel=1): %h", op_add);
        end

        // ------------------------------------------------------------
        // Scenario: clock_disabled (CE=0) - DC retains its value
        // ------------------------------------------------------------
        // First, set DC to 1 via WE_PSW (DO[1]=1)
        // Use op_do_ki with KI=8'h02 (bit1=1), WE_PSW=1
        drive_and_check(1'b1, op_do_ki, 1'b1, 8'h00, 8'h02, 1'b1);

        // Now disable CE and change KI to 8'h00 (would make DO[1]=0 if CE were enabled)
        drive_and_check(1'b0, op_do_ki, 1'b1, 8'h00, 8'h00, 1'b1);

        // ------------------------------------------------------------
        // Scenario: digit_carry_selected (DC_Sel = 1)
        // DC_Sel = ALU_Op[5] & ALU_Op[4]
        // When DC_Sel=1, DC is set to C3 (carry from lower nibble addition)
        // ------------------------------------------------------------
        // Ensure W = 8'h05
        w_value = 8'h05;
        CE     <= 1'b1;
        ALU_Op <= op_write_w;
        WE_PSW <= 1'b0;
        DI     <= 8'h00;
        KI     <= w_value;
        @(posedge Clk);
        @(negedge Clk);

        // Test C3=0: KI=8'h03, W=8'h05 => 3+5=8, no lower nibble carry
        drive_and_check(1'b1, op_add, 1'b0, 8'h00, 8'h03, 1'b0);

        // Test C3=1: KI=8'h0C, W=8'h05 => 12+5=17, lower nibble carry
        drive_and_check(1'b1, op_add, 1'b0, 8'h00, 8'h0C, 1'b1);

        // ------------------------------------------------------------
        // Scenario: psw_write_enabled (WE_PSW=1, DC_Sel=0)
        // DC is set to DO[1]
        // ------------------------------------------------------------
        // Use op_do_ki with DC_Sel=0 (ALU_Op[5:4] != 11)
        // Test DO[1]=0: KI=8'h04 (bit1=0)
        drive_and_check(1'b1, op_do_ki, 1'b1, 8'h00, 8'h04, 1'b0);

        // Test DO[1]=1: KI=8'h02 (bit1=1)
        drive_and_check(1'b1, op_do_ki, 1'b1, 8'h00, 8'h02, 1'b1);

        // ------------------------------------------------------------
        // Scenario: psw_write_disabled (WE_PSW=0, DC_Sel=0)
        // DC retains its value
        // ------------------------------------------------------------
        // First set DC=1 via WE_PSW
        drive_and_check(1'b1, op_do_ki, 1'b1, 8'h00, 8'h02, 1'b1);

        // Now disable WE_PSW, change KI to 8'h00 (DO[1]=0)
        drive_and_check(1'b1, op_do_ki, 1'b0, 8'h00, 8'h00, 1'b1);

        // Also test with DC_Sel=0, WE_PSW=0, but change conditions that would affect C3
        // Use addition opcode but with DC_Sel=0 (ALU_Op[5:4]=00)
        // We need an opcode that does addition but with DC_Sel=0
        // Use the same high/lo bits as op_add but clear bits [5:4]
        begin
            logic [11:0] op_add_no_dc;
            op_add_no_dc = {op_add[11:6], 2'b00, op_add[3:0]};
            // Ensure W is still 5
            w_value = 8'h05;
            CE     <= 1'b1;
            ALU_Op <= op_write_w;
            WE_PSW <= 1'b0;
            DI     <= 8'h00;
            KI     <= w_value;
            @(posedge Clk);
            @(negedge Clk);
            // Now addition with C3=1 (KI=0x0C, W=5) but DC_Sel=0, WE_PSW=0
            drive_and_check(1'b1, op_add_no_dc, 1'b0, 8'h00, 8'h0C, 1'b1);
        end

        // ------------------------------------------------------------
        // Priority: DC_Sel=1 overrides WE_PSW
        // ------------------------------------------------------------
        // Ensure W = 8'h05
        w_value = 8'h05;
        CE     <= 1'b1;
        ALU_Op <= op_write_w;
        WE_PSW <= 1'b0;
        DI     <= 8'h00;
        KI     <= w_value;
        @(posedge Clk);
        @(negedge Clk);

        // C3=0, WE_PSW=1, DO[1]=1 (KI=0x03: DO=0x03, bit1=1)
        // DC_Sel should win: DC=0
        drive_and_check(1'b1, op_add, 1'b1, 8'h00, 8'h03, 1'b0);

        // C3=1, WE_PSW=1, DO[1]=0 (KI=0x0C: DO=0x0C, bit1=0)
        // DC_Sel should win: DC=1
        drive_and_check(1'b1, op_add, 1'b1, 8'h00, 8'h0C, 1'b1);

        // ------------------------------------------------------------
        // Corner: Reset active during operation
        // ------------------------------------------------------------
        // Set DC=1 via WE_PSW
        drive_and_check(1'b1, op_do_ki, 1'b1, 8'h00, 8'h02, 1'b1);

        // Apply reset
        Rst <= 1'b1;
        @(posedge Clk);
        @(negedge Clk);
        if (DC !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not cleared on reset. Expected 0, got %b", DC);
        end
        expected_dc = 1'b0;
        Rst <= 1'b0;
        @(negedge Clk);

        // ------------------------------------------------------------
        // Corner: CE=0 and reset
        // ------------------------------------------------------------
        // Set DC=1
        drive_and_check(1'b1, op_do_ki, 1'b1, 8'h00, 8'h02, 1'b1);

        // CE=0, then apply reset
        CE <= 1'b0;
        @(posedge Clk);
        Rst <= 1'b1;
        @(posedge Clk);
        @(negedge Clk);
        if (DC !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not cleared on reset with CE=0. Expected 0, got %b", DC);
        end
        expected_dc = 1'b0;
        Rst <= 1'b0;
        @(negedge Clk);

        // All tests passed
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        $finish;
    end

endmodule
