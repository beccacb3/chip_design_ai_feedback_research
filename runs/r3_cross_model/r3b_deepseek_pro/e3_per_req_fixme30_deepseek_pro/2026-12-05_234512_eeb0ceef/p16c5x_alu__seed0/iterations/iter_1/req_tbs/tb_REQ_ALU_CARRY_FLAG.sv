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

    // Clock generation
    always #5 Clk = ~Clk;

    // ALU_Op encoding constants (derived from DUT internal signal definitions)
    // A_Sel: ALU_Op[11:10]  (00=KI, 01=DI, 10=?, 11=?)
    // B_Sel: ALU_Op[9:8]    (00=0, 01=W, 10=?, 11=?)
    // B_Inv: ALU_Op[7]
    // C_In:  ALU_Op[6]
    // LU_Op: ALU_Op[5:4]    (00=OR, 01=AND, 10=XOR, 11=NOT)
    // Operation select: ALU_Op[3:0]
    //   Bit 0: C_Sel
    //   Bit 1: S_Dir
    //   Bits 3:2: operation mode (00=logical, 01=addition, 10=shift, 11=bit ops)
    localparam OP_MODE_LOGICAL  = 2'b00;
    localparam OP_MODE_ADD      = 2'b01;
    localparam OP_MODE_SHIFT    = 2'b10;
    localparam OP_MODE_BIT      = 2'b11;

    // Task to apply reset and verify C is cleared
    task automatic apply_reset();
        Rst    <= 1'b1;
        CE     <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI     <= 8'h00;
        KI     <= 8'h00;
        @(posedge Clk);
        #1;
        if (C !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] reset_active - Expected C=0 after reset, got C=%b", C);
        end
        Rst <= 1'b0;
        @(posedge Clk);
        #1;
    endtask

    // Task to wait for a positive clock edge and check C
    task automatic check_carry_after_edge(input logic exp_val, input string reason);
        @(posedge Clk);
        #1;
        if (C !== exp_val) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] %s - Expected C=%b, got C=%b", reason, exp_val, C);
        end
    endtask

    // Task to load W register with a value using a logical operation
    // Uses: A=DI, B=0, OR, C_Sel=0, WE_W=1 (operation mode logical)
    task automatic load_W(input [7:0] value);
        DI     <= value;
        ALU_Op <= {2'b01, 2'b00, 1'b0, 1'b0, 2'b00, OP_MODE_LOGICAL, 1'b0, 1'b0};
        CE     <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        #1;
    endtask

    // Task to perform addition and check carry
    // A=KI, B=W, B_Inv=0, C_In as specified, C_Sel=1
    task automatic test_addition_carry(
        input [7:0] a_val,
        input [7:0] b_val,
        input       carry_in,
        input       exp_carry,
        input string scenario
    );
        // Load W with b_val
        load_W(b_val);
        // Configure addition: A=KI, B=W, no invert, carry_in, C_Sel=1
        KI     <= a_val;
        ALU_Op <= {2'b00, 2'b01, 1'b0, carry_in, 2'b00, OP_MODE_ADD, 1'b0, 1'b1};
        CE     <= 1'b1;
        WE_PSW <= 1'b0;
        check_carry_after_edge(exp_carry, scenario);
    endtask

    // Task to test shift carry
    // A=KI, S_Dir as specified, C_Sel=1
    task automatic test_shift_carry(
        input [7:0] a_val,
        input       shift_left,
        input       exp_carry,
        input string scenario
    );
        KI     <= a_val;
        ALU_Op <= {2'b00, 2'b00, 1'b0, 1'b0, 2'b00, OP_MODE_SHIFT, shift_left, 1'b1};
        CE     <= 1'b1;
        WE_PSW <= 1'b0;
        check_carry_after_edge(exp_carry, scenario);
    endtask

    // Task to test PSW write (C_Sel=0, WE_PSW=1)
    // Uses logical operation to pass DI to DO
    task automatic test_psw_write(
        input [7:0] do_val,
        input       exp_carry,
        input string scenario
    );
        DI     <= do_val;
        ALU_Op <= {2'b01, 2'b00, 1'b0, 1'b0, 2'b00, OP_MODE_LOGICAL, 1'b0, 1'b0};
        CE     <= 1'b1;
        WE_PSW <= 1'b1;
        check_carry_after_edge(exp_carry, scenario);
    endtask

    // Task to test C hold when C_Sel=0 and WE_PSW=0
    task automatic test_c_hold(
        input       exp_carry,
        input string scenario
    );
        DI     <= 8'hAA;
        ALU_Op <= {2'b01, 2'b00, 1'b0, 1'b0, 2'b00, OP_MODE_LOGICAL, 1'b0, 1'b0};
        CE     <= 1'b1;
        WE_PSW <= 1'b0;
        check_carry_after_edge(exp_carry, scenario);
    endtask

    // Task to test C hold when CE=0
    task automatic test_clock_disabled(
        input       exp_carry,
        input string scenario
    );
        CE     <= 1'b0;
        WE_PSW <= 1'b1;
        DI     <= 8'h00;
        ALU_Op <= {2'b01, 2'b00, 1'b0, 1'b0, 2'b00, OP_MODE_LOGICAL, 1'b0, 1'b0};
        check_carry_after_edge(exp_carry, scenario);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk    = 1'b0;
        Rst    = 1'b0;
        CE     = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI     = 8'h00;
        KI     = 8'h00;

        // ============================================
        // Test 1: reset_active
        // ============================================
        apply_reset();
        $display("PASS: reset_active - C=0 after reset");

        // ============================================
        // Test 2: carry_from_addition
        // ============================================
        // 0xFF + 0x01 = 0x100 -> C=1
        test_addition_carry(8'hFF, 8'h01, 1'b0, 1'b1, "carry_from_addition - 0xFF+0x01");
        $display("PASS: carry_from_addition - 0xFF+0x01 -> C=1");

        // 0x01 + 0x01 = 0x02 -> C=0
        test_addition_carry(8'h01, 8'h01, 1'b0, 1'b0, "carry_from_addition - 0x01+0x01");
        $display("PASS: carry_from_addition - 0x01+0x01 -> C=0");

        // 0xFF + 0x00 + 1 = 0x100 -> C=1
        test_addition_carry(8'hFF, 8'h00, 1'b1, 1'b1, "carry_from_addition - 0xFF+0x00+1");
        $display("PASS: carry_from_addition - 0xFF+0x00+1 -> C=1");

        // 0x01 + 0x01 + 1 = 0x03 -> C=0
        test_addition_carry(8'h01, 8'h01, 1'b1, 1'b0, "carry_from_addition - 0x01+0x01+1");
        $display("PASS: carry_from_addition - 0x01+0x01+1 -> C=0");

        // 0x80 + 0x80 = 0x100 -> C=1
        test_addition_carry(8'h80, 8'h80, 1'b0, 1'b1, "carry_from_addition - 0x80+0x80");
        $display("PASS: carry_from_addition - 0x80+0x80 -> C=1");

        // 0x7F + 0x01 = 0x80 -> C=0
        test_addition_carry(8'h7F, 8'h01, 1'b0, 1'b0, "carry_from_addition - 0x7F+0x01");
        $display("PASS: carry_from_addition - 0x7F+0x01 -> C=0");

        // ============================================
        // Test 3: psw_write_enabled
        // ============================================
        // C_Sel=0, WE_PSW=1 -> C loads DO[0]
        test_psw_write(8'h01, 1'b1, "psw_write_enabled - DO[0]=1");
        $display("PASS: psw_write_enabled - DO[0]=1 -> C=1");

        test_psw_write(8'hFE, 1'b0, "psw_write_enabled - DO[0]=0");
        $display("PASS: psw_write_enabled - DO[0]=0 -> C=0");

        test_psw_write(8'hFF, 1'b1, "psw_write_enabled - DO[0]=1 (0xFF)");
        $display("PASS: psw_write_enabled - DO[0]=1 (0xFF) -> C=1");

        test_psw_write(8'h00, 1'b0, "psw_write_enabled - DO[0]=0 (0x00)");
        $display("PASS: psw_write_enabled - DO[0]=0 (0x00) -> C=0");

        // ============================================
        // Test 4: psw_write_disabled
        // ============================================
        // First set C=1 via addition
        test_addition_carry(8'hFF, 8'h01, 1'b0, 1'b1, "psw_write_disabled - set C=1");
        // Now C_Sel=0, WE_PSW=0 -> C should hold at 1
        test_c_hold(1'b1, "psw_write_disabled - C holds at 1");
        $display("PASS: psw_write_disabled - C holds when WE_PSW=0");

        // Verify C holds for multiple cycles
        repeat (3) begin
            test_c_hold(1'b1, "psw_write_disabled - C holds multiple cycles");
        end
        $display("PASS: psw_write_disabled - C holds for multiple cycles");

        // ============================================
        // Test 5: clock_disabled
        // ============================================
        // C is currently 1 from previous test
        // CE=0 -> C should hold even with WE_PSW=1
        test_clock_disabled(1'b1, "clock_disabled - C holds when CE=0");
        $display("PASS: clock_disabled - C holds when CE=0");

        // Verify C holds for multiple cycles with CE=0
        repeat (2) begin
            test_clock_disabled(1'b1, "clock_disabled - C holds multiple cycles");
        end
        $display("PASS: clock_disabled - C holds for multiple cycles with CE=0");

        // ============================================
        // Test 6: carry_from_shift_right
        // ============================================
        // Reset to clear C
        apply_reset();

        // Shift right: S_Dir=0, C receives A[0]
        // A[0]=1 -> C=1
        test_shift_carry(8'h01, 1'b0, 1'b1, "carry_from_shift_right - A[0]=1");
        $display("PASS: carry_from_shift_right - A[0]=1 -> C=1");

        // A[0]=0 -> C=0
        test_shift_carry(8'hFE, 1'b0, 1'b0, "carry_from_shift_right - A[0]=0");
        $display("PASS: carry_from_shift_right - A[0]=0 -> C=0");

        // A=0xFF -> A[0]=1 -> C=1
        test_shift_carry(8'hFF, 1'b0, 1'b1, "carry_from_shift_right - A=0xFF");
        $display("PASS: carry_from_shift_right - A=0xFF -> C=1");

        // A=0x00 -> A[0]=0 -> C=0
        test_shift_carry(8'h00, 1'b0, 1'b0, "carry_from_shift_right - A=0x00");
        $display("PASS: carry_from_shift_right - A=0x00 -> C=0");

        // A=0x55 -> A[0]=1 -> C=1
        test_shift_carry(8'h55, 1'b0, 1'b1, "carry_from_shift_right - A=0x55");
        $display("PASS: carry_from_shift_right - A=0x55 -> C=1");

        // ============================================
        // Test 7: carry_from_shift_left
        // ============================================
        // Shift left: S_Dir=1, C receives A[7]
        // A[7]=1 -> C=1
        test_shift_carry(8'h80, 1'b1, 1'b1, "carry_from_shift_left - A[7]=1");
        $display("PASS: carry_from_shift_left - A[7]=1 -> C=1");

        // A[7]=0 -> C=0
        test_shift_carry(8'h7F, 1'b1, 1'b0, "carry_from_shift_left - A[7]=0");
        $display("PASS: carry_from_shift_left - A[7]=0 -> C=0");

        // A=0xFF -> A[7]=1 -> C=1
        test_shift_carry(8'hFF, 1'b1, 1'b1, "carry_from_shift_left - A=0xFF");
        $display("PASS: carry_from_shift_left - A=0xFF -> C=1");

        // A=0x00 -> A[7]=0 -> C=0
        test_shift_carry(8'h00, 1'b1, 1'b0, "carry_from_shift_left - A=0x00");
        $display("PASS: carry_from_shift_left - A=0x00 -> C=0");

        // A=0xAA -> A[7]=1 -> C=1
        test_shift_carry(8'hAA, 1'b1, 1'b1, "carry_from_shift_left - A=0xAA");
        $display("PASS: carry_from_shift_left - A=0xAA -> C=1");

        // ============================================
        // Final: reset clears C after it was set
        // ============================================
        // Set C=1 via addition
        test_addition_carry(8'hFF, 8'h01, 1'b0, 1'b1, "final - set C=1 before reset");
        // Apply reset and verify C=0
        apply_reset();
        $display("PASS: reset clears C after it was set");

        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        $finish;
    end

endmodule
