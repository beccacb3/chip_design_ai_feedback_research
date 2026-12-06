module tb_REQ_ALU_SHIFT_ROTATE;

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
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DO mismatch. Expected %h, got %h",
                   test_name, expected_DO, actual_DO);
        end
        if (actual_W !== expected_W) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: W mismatch. Expected %h, got %h",
                   test_name, expected_W, actual_W);
        end
        if (actual_Z !== expected_Z) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Z mismatch. Expected %b, got %b",
                   test_name, expected_Z, actual_Z);
        end
        if (actual_DC !== expected_DC) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: DC mismatch. Expected %b, got %b",
                   test_name, expected_DC, actual_DC);
        end
        if (actual_C !== expected_C) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: C mismatch. Expected %b, got %b",
                   test_name, expected_C, actual_C);
        end
        if (actual_g !== expected_g) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: g mismatch. Expected %b, got %b",
                   test_name, expected_g, actual_g);
        end
        if (actual_Z_Tst !== expected_Z_Tst) begin
            $fatal(1, "FAIL: [REQ_ALU_SHIFT_ROTATE] %s: Z_Tst mismatch. Expected %b, got %b",
                   test_name, expected_Z_Tst, actual_Z_Tst);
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
        $finish;
    end

endmodule
