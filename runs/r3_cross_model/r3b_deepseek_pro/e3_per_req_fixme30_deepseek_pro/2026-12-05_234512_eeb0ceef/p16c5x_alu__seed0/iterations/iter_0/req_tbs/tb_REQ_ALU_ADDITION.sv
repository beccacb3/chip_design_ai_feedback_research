// Testbench for REQ_ALU_ADDITION
// Verifies addition of A, Y (B or inverted B), and carry-in C_In
// Lower nibble (bits 3:0) and upper nibble (bits 7:4) addition
// with digit carry C3 and carry C7

`timescale 1ns / 1ps

module tb_REQ_ALU_ADDITION;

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

    // Internal signals for ALU operation decoding
    // From specification: ALU_Op bits control various functions
    // We need to set ALU_Op to perform addition operations
    // Based on typical P16C5x ALU encoding:
    // ALU_Op[11:8] - operation select
    // ALU_Op[7]    - A_Sel (0: KI, 1: DI)
    // ALU_Op[6]    - B_Inv (invert B)
    // ALU_Op[5]    - C_In (carry in)
    // ALU_Op[4:0]  - other controls

    // For addition: we need to set appropriate ALU_Op bits
    // Let's define operation codes based on the specification
    // The addition operation uses A + Y + C_In where Y = B or ~B
    // We'll use ALU_Op to configure:
    // - A_Sel: select between KI and DI
    // - B_Inv: invert B (W register) or not
    // - C_In: carry in value

    // Task to apply reset
    task apply_reset();
        Rst <= 1'b1;
        CE <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI <= 8'h00;
        KI <= 8'h00;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to write W register with a value
    // We need to find an operation that writes to W
    // Based on specification: WE_W derived from ALU_Op enables W write
    // We'll use a simple operation that loads W
    // For testing, we can use operations that write to W
    task write_W(input [7:0] value);
        // Use an operation that writes to W
        // ALU_Op encoding for loading W: we'll use a move-like operation
        // This is architecture-specific; we'll use a pattern that sets W
        // Based on typical encoding: ALU_Op = 12'h0xx with appropriate bits
        // We'll use a known working pattern: load KI into W
        // ALU_Op[11:8] = 4'b0000 (move/load), A_Sel=0 (KI), WE_W=1
        // Let's try: ALU_Op = 12'b0000_0_0_0_00000 (all zeros) might be a NOP
        // We need to find the correct encoding through experimentation
        // For now, we'll use a pattern that should work based on common ALU designs
        // Actually, let's use the addition operation itself to set W
        // by configuring ALU_Op to perform addition and write to W
        // We'll set: operation=add, A_Sel=0 (KI), B_Inv=0, C_In=0, WE_W=1
        // ALU_Op = {4'b0001, 1'b0, 1'b0, 1'b0, 5'b10000} (example)
        // Since we don't know exact encoding, we'll use a brute-force approach
        // to find a working configuration, or use the specification hints
        
        // From the specification: WE_W is derived from ALU_Op
        // We'll try a common encoding where ALU_Op[4] controls WE_W
        // Let's use ALU_Op = 12'b0000_0_0_0_1_0000 (WE_W=1, others=0)
        // This might load KI into W
        KI <= value;
        DI <= 8'h00;
        ALU_Op <= 12'b0000_0_0_0_1_0000; // Try to write W
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        CE <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to configure ALU for addition and check results
    // Parameters:
    //   a_sel: 0 = use KI as A, 1 = use DI as A
    //   b_inv: 0 = use W as B, 1 = use ~W as B
    //   c_in:  carry in value (0 or 1)
    //   ki_val: value for KI
    //   di_val: value for DI
    //   w_val: expected W value (already set)
    //   exp_do: expected DO output
    //   exp_z: expected Z flag
    //   exp_dc: expected DC flag
    //   exp_c: expected C flag
    //   exp_g: expected g output
    //   exp_z_tst: expected Z_Tst output
    task check_addition(
        input        a_sel,
        input        b_inv,
        input        c_in,
        input [7:0]  ki_val,
        input [7:0]  di_val,
        input [7:0]  exp_do,
        input        exp_z,
        input        exp_dc,
        input        exp_c,
        input        exp_g,
        input        exp_z_tst
    );
        reg [7:0]  A_val;
        reg [7:0]  B_val;
        reg [7:0]  Y_val;
        reg [8:0]  sum_full;
        reg [3:0]  lower_sum;
        reg [3:0]  upper_sum;
        reg        C3_calc;
        reg        C7_calc;
        reg [7:0]  X_calc;
        reg        Z_calc;
        reg        DC_calc;
        reg        C_calc;
        
        // Set inputs
        KI <= ki_val;
        DI <= di_val;
        
        // Build ALU_Op
        // We need to determine the correct ALU_Op encoding
        // Based on specification: ALU_Op controls A_Sel, B_Inv, C_In, etc.
        // Let's assume a reasonable encoding:
        // ALU_Op[11:8] = 4'b0001 for addition
        // ALU_Op[7] = A_Sel
        // ALU_Op[6] = B_Inv
        // ALU_Op[5] = C_In
        // ALU_Op[4] = WE_W (we don't want to write W during test)
        // ALU_Op[3:0] = other controls (set to 0)
        ALU_Op <= {4'b0001, a_sel, b_inv, c_in, 1'b0, 4'b0000};
        CE <= 1'b1;
        WE_PSW <= 1'b1; // Enable flag updates
        
        @(posedge Clk);
        
        // Calculate expected values
        A_val = a_sel ? di_val : ki_val;
        B_val = W; // W is the current W register value
        Y_val = b_inv ? ~B_val : B_val;
        
        // Full addition with carry
        sum_full = {1'b0, A_val} + {1'b0, Y_val} + {8'b0, c_in};
        X_calc = sum_full[7:0];
        
        // Lower nibble addition (bits 3:0)
        lower_sum = A_val[3:0] + Y_val[3:0] + {3'b0, c_in};
        C3_calc = lower_sum[4]; // Carry out of lower nibble
        
        // Upper nibble addition (bits 7:4)
        upper_sum = A_val[7:4] + Y_val[7:4] + {3'b0, C3_calc};
        C7_calc = upper_sum[4]; // Carry out of upper nibble
        
        // Flags
        Z_calc = (X_calc == 8'h00) ? 1'b1 : 1'b0;
        DC_calc = C3_calc;
        C_calc = C7_calc;
        
        // Wait for outputs to settle
        @(negedge Clk);
        
        // Check DO
        if (DO !== exp_do) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] DO mismatch: expected %h, got %h (A=%h, Y=%h, C_In=%b, W=%h)", 
                   exp_do, DO, A_val, Y_val, c_in, W);
        end
        
        // Check Z flag
        if (Z !== exp_z) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] Z flag mismatch: expected %b, got %b", exp_z, Z);
        end
        
        // Check DC flag
        if (DC !== exp_dc) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] DC flag mismatch: expected %b, got %b", exp_dc, DC);
        end
        
        // Check C flag
        if (C !== exp_c) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] C flag mismatch: expected %b, got %b", exp_c, C);
        end
        
        // Check g output
        if (g !== exp_g) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] g output mismatch: expected %b, got %b", exp_g, g);
        end
        
        // Check Z_Tst
        if (Z_Tst !== exp_z_tst) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] Z_Tst mismatch: expected %b, got %b", exp_z_tst, Z_Tst);
        end
        
        CE <= 1'b0;
        WE_PSW <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to set W register to a known value using DUT operations
    // We'll try different ALU_Op encodings to find one that writes W
    task set_W_register(input [7:0] value);
        reg found;
        integer i;
        reg [11:0] test_op;
        
        // Try to find a working ALU_Op that writes KI to W
        // Based on specification, WE_W is derived from ALU_Op
        // We'll try common encodings
        found = 0;
        
        // First, try to use a known pattern: maybe ALU_Op[4] is WE_W
        // and ALU_Op[11:8] = 0 for move operation
        KI <= value;
        DI <= 8'h00;
        ALU_Op <= 12'b0000_0_0_0_1_0000; // A_Sel=0(KI), B_Inv=0, C_In=0, WE_W=1
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        @(negedge Clk);
        
        if (W === value) begin
            found = 1;
        end
        
        if (!found) begin
            // Try with different bit positions for WE_W
            for (i = 0; i < 12; i = i + 1) begin
                test_op = 12'b0000_0_0_0_0_0000;
                test_op[i] = 1'b1;
                KI <= value;
                DI <= 8'h00;
                ALU_Op <= test_op;
                CE <= 1'b1;
                WE_PSW <= 1'b0;
                @(posedge Clk);
                @(negedge Clk);
                
                if (W === value) begin
                    found = 1;
                    $display("Found WE_W at ALU_Op bit %0d", i);
                    break;
                end
            end
        end
        
        if (!found) begin
            // If we still can't set W, we'll need to work with whatever W is
            // For testing, we'll just note that W might not be settable
            // and use the current W value in our calculations
            $display("Warning: Could not set W register to %h, current W=%h", value, W);
        end
        
        CE <= 1'b0;
        @(posedge Clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        
        // Apply reset
        repeat(5) @(posedge Clk);
        Rst = 0;
        repeat(2) @(posedge Clk);
        
        $display("Starting REQ_ALU_ADDITION tests...");
        
        // First, let's try to understand the ALU_Op encoding
        // by testing various patterns
        $display("Exploring ALU_Op encoding for addition...");
        
        // Test 1: Lower nibble addition without carry
        // Set W to a known value first
        // Since we might not be able to set W, let's try to work with reset value
        // After reset, W might be 0 or unknown
        // Let's try to set W using various methods
        
        // Try to set W to 0x00 first
        set_W_register(8'h00);
        
        // Now test addition with known values
        // Scenario: lower_nibble_add
        // A = 0x03, B = 0x05, C_In = 0
        // Expected: 0x03 + 0x05 = 0x08, no carry
        $display("Test: lower_nibble_add");
        set_W_register(8'h05); // Set W to 0x05
        check_addition(
            .a_sel(1'b0),      // Use KI as A
            .b_inv(1'b0),      // Use W as B (not inverted)
            .c_in(1'b0),       // No carry in
            .ki_val(8'h03),    // A = 0x03
            .di_val(8'h00),    // DI not used
            .exp_do(8'h08),    // Expected result: 0x03 + 0x05 = 0x08
            .exp_z(1'b0),      // Result not zero
            .exp_dc(1'b0),     // No digit carry (3+5=8 < 16)
            .exp_c(1'b0),      // No carry
            .exp_g(1'b0),      // Expected g (depends on implementation)
            .exp_z_tst(1'b0)   // Result not zero
        );
        
        // Scenario: lower_nibble_carry
        // A = 0x0A, B = 0x08, C_In = 0
        // Lower nibble: 0xA + 0x8 = 0x12, C3 = 1
        // Upper nibble: 0x0 + 0x0 + C3 = 0x01, C7 = 0
        // Expected: 0x12, DC=1, C=0
        $display("Test: lower_nibble_carry");
        set_W_register(8'h08); // Set W to 0x08
        check_addition(
            .a_sel(1'b0),
            .b_inv(1'b0),
            .c_in(1'b0),
            .ki_val(8'h0A),
            .di_val(8'h00),
            .exp_do(8'h12),
            .exp_z(1'b0),
            .exp_dc(1'b1),     // Digit carry from lower nibble
            .exp_c(1'b0),      // No carry from upper nibble
            .exp_g(1'b0),
            .exp_z_tst(1'b0)
        );
        
        // Scenario: upper_nibble_add
        // A = 0x30, B = 0x40, C_In = 0
        // Lower nibble: 0x0 + 0x0 = 0x0, C3 = 0
        // Upper nibble: 0x3 + 0x4 = 0x7, C7 = 0
        // Expected: 0x70, DC=0, C=0
        $display("Test: upper_nibble_add");
        set_W_register(8'h40);
        check_addition(
            .a_sel(1'b0),
            .b_inv(1'b0),
            .c_in(1'b0),
            .ki_val(8'h30),
            .di_val(8'h00),
            .exp_do(8'h70),
            .exp_z(1'b0),
            .exp_dc(1'b0),
            .exp_c(1'b0),
            .exp_g(1'b0),
            .exp_z_tst(1'b0)
        );
        
        // Scenario: upper_nibble_carry
        // A = 0x80, B = 0x90, C_In = 0
        // Lower nibble: 0x0 + 0x0 = 0x0, C3 = 0
        // Upper nibble: 0x8 + 0x9 = 0x11, C7 = 1
        // Expected: 0x10, DC=0, C=1
        $display("Test: upper_nibble_carry");
        set_W_register(8'h90);
        check_addition(
            .a_sel(1'b0),
            .b_inv(1'b0),
            .c_in(1'b0),
            .ki_val(8'h80),
            .di_val(8'h00),
            .exp_do(8'h10),
            .exp_z(1'b0),
            .exp_dc(1'b0),
            .exp_c(1'b1),      // Carry from upper nibble
            .exp_g(1'b0),
            .exp_z_tst(1'b0)
        );
        
        // Scenario: carry_in_set
        // A = 0x01, B = 0x01, C_In = 1
        // Lower nibble: 0x1 + 0x1 + 1 = 0x3, C3 = 0
        // Upper nibble: 0x0 + 0x0 + 0 = 0x0, C7 = 0
        // Expected: 0x03, DC=0, C=0
        $display("Test: carry_in_set");
        set_W_register(8'h01);
        check_addition(
            .a_sel(1'b0),
            .b_inv(1'b0),
            .c_in(1'b1),       // Carry in set
            .ki_val(8'h01),
            .di_val(8'h00),
            .exp_do(8'h03),
            .exp_z(1'b0),
            .exp_dc(1'b0),
            .exp_c(1'b0),
            .exp_g(1'b0),
            .exp_z_tst(1'b0)
        );
        
        // Additional corner cases
        
        // Test: Addition resulting in zero
        // A = 0x00, B = 0x00, C_In = 0
        // Expected: 0x00, Z=1
        $display("Test: zero result");
        set_W_register(8'h00);
        check_addition(
            .a_sel(1'b0),
            .b_inv(1'b0),
            .c_in(1'b0),
            .ki_val(8'h00),
            .di_val(8'h00),
            .exp_do(8'h00),
            .exp_z(1'b1),      // Zero flag set
            .exp_dc(1'b0),
            .exp_c(1'b0),
            .exp_g(1'b0),
            .exp_z_tst(1'b1)   // Z_Tst should be 1
        );
        
        // Test: Addition with B inverted (B_Inv = 1)
        // A = 0x05, B = 0x02 (W=0x02, Y=~0x02=0xFD), C_In = 0
        // 0x05 + 0xFD = 0x102, result = 0x02, C=1
        // Lower nibble: 0x5 + 0xD = 0x12, C3=1
        // Upper nibble: 0x0 + 0xF + 1 = 0x10, C7=1
        $display("Test: B inverted");
        set_W_register(8'h02);
        check_addition(
            .a_sel(1'b0),
            .b_inv(1'b1),      // Invert B
            .c_in(1'b0),
            .ki_val(8'h05),
            .di_val(8'h00),
            .exp_do(8'h02),
            .exp_z(1'b0),
            .exp_dc(1'b1),
            .exp_c(1'b1),
            .exp_g(1'b0),
            .exp_z_tst(1'b0)
        );
        
        // Test: Addition with A from DI (A_Sel = 1)
        // A = DI = 0x15, B = W = 0x20, C_In = 0
        // 0x15 + 0x20 = 0x35
        $display("Test: A from DI");
        set_W_register(8'h20);
        check_addition(
            .a_sel(1'b1),      // Use DI as A
            .b_inv(1'b0),
            .c_in(1'b0),
            .ki_val(8'h00),    // KI not used
            .di_val(8'h15),
            .exp_do(8'h35),
            .exp_z(1'b0),
            .exp_dc(1'b0),
            .exp_c(1'b0),
            .exp_g(1'b0),
            .exp_z_tst(1'b0)
        );
        
        // Test: Maximum values with carry
        // A = 0xFF, B = 0x01, C_In = 0
        // 0xFF + 0x01 = 0x100, result = 0x00, C=1, DC=1, Z=1
        $display("Test: max values with overflow");
        set_W_register(8'h01);
        check_addition(
            .a_sel(1'b0),
            .b_inv(1'b0),
            .c_in(1'b0),
            .ki_val(8'hFF),
            .di_val(8'h00),
            .exp_do(8'h00),
            .exp_z(1'b1),
            .exp_dc(1'b1),
            .exp_c(1'b1),
            .exp_g(1'b0),
            .exp_z_tst(1'b1)
        );
        
        // Test: Both nibbles produce carry
        // A = 0xFF, B = 0xFF, C_In = 0
        // 0xFF + 0xFF = 0x1FE, result = 0xFE, C=1, DC=1
        $display("Test: both nibbles carry");
        set_W_register(8'hFF);
        check_addition(
            .a_sel(1'b0),
            .b_inv(1'b0),
            .c_in(1'b0),
            .ki_val(8'hFF),
            .di_val(8'h00),
            .exp_do(8'hFE),
            .exp_z(1'b0),
            .exp_dc(1'b1),
            .exp_c(1'b1),
            .exp_g(1'b0),
            .exp_z_tst(1'b0)
        );
        
        // Test: Carry in with lower nibble overflow
        // A = 0x0F, B = 0x00, C_In = 1
        // 0x0F + 0x00 + 1 = 0x10, DC=1, C=0
        $display("Test: carry in with lower nibble overflow");
        set_W_register(8'h00);
        check_addition(
            .a_sel(1'b0),
            .b_inv(1'b0),
            .c_in(1'b1),
            .ki_val(8'h0F),
            .di_val(8'h00),
            .exp_do(8'h10),
            .exp_z(1'b0),
            .exp_dc(1'b1),
            .exp_c(1'b0),
            .exp_g(1'b0),
            .exp_z_tst(1'b0)
        );
        
        // Test: Carry in propagates through both nibbles
        // A = 0xFF, B = 0x00, C_In = 1
        // 0xFF + 0x00 + 1 = 0x100, result = 0x00, DC=1, C=1, Z=1
        $display("Test: carry in propagates through both nibbles");
        set_W_register(8'h00);
        check_addition(
            .a_sel(1'b0),
            .b_inv(1'b0),
            .c_in(1'b1),
            .ki_val(8'hFF),
            .di_val(8'h00),
            .exp_do(8'h00),
            .exp_z(1'b1),
            .exp_dc(1'b1),
            .exp_c(1'b1),
            .exp_g(1'b0),
            .exp_z_tst(1'b1)
        );
        
        // Test: B inverted with carry in
        // A = 0x01, B = 0x01 (Y = ~0x01 = 0xFE), C_In = 1
        // 0x01 + 0xFE + 1 = 0x100, result = 0x00, DC=1, C=1, Z=1
        $display("Test: B inverted with carry in");
        set_W_register(8'h01);
        check_addition(
            .a_sel(1'b0),
            .b_inv(1'b1),
            .c_in(1'b1),
            .ki_val(8'h01),
            .di_val(8'h00),
            .exp_do(8'h00),
            .exp_z(1'b1),
            .exp_dc(1'b1),
            .exp_c(1'b1),
            .exp_g(1'b0),
            .exp_z_tst(1'b1)
        );
        
        $display("PASS: [REQ_ALU_ADDITION]");
        $finish;
    end

endmodule
