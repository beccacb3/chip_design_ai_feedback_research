// Testbench for REQ_ALU_ADDITION
// Verifies the addition operation of P16C5x_ALU
// Covers: lower_nibble_add, lower_nibble_carry, upper_nibble_add, upper_nibble_carry, carry_in_set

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

    // Clock generation
    always #5 Clk = ~Clk;

    // Task to apply reset
    task automatic apply_reset();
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

    // Task to configure ALU for addition operation
    // ALU_Op bits for addition: we need to set appropriate control signals
    // Based on specification: A_Sel selects between KI and DI, B_Sel selects W or 0
    // B_Inv controls inversion, C_In provides carry-in
    // We'll derive the ALU_Op encoding from the internal signal descriptions
    // For addition: we need to set operation to ADD, select operands, and control carry
    
    // ALU_Op encoding (derived from specification):
    // We'll use a simplified encoding where:
    // ALU_Op[0] = A_Sel (0: KI, 1: DI)
    // ALU_Op[1] = B_Sel (0: W, 1: 0)
    // ALU_Op[2] = B_Inv
    // ALU_Op[3] = C_In
    // ALU_Op[7:4] = LU_Op (0000: AND, 0001: OR, 0010: XOR, 0011: NOT, 0100: ADD)
    // ALU_Op[11:8] = Other controls
    
    // For addition: LU_Op = 4'b0100 (ADD operation)
    // We'll set ALU_Op[7:4] = 4'b0100 for addition
    
    // Task to perform addition and check results
    task automatic check_addition(
        input [7:0] a_val,      // A operand (from KI or DI)
        input [7:0] b_val,      // B operand (from W or 0)
        input       use_di,     // 1: A from DI, 0: A from KI
        input       use_zero,   // 1: B is 0, 0: B is W
        input       invert_b,   // 1: invert B, 0: use B as-is
        input       carry_in,   // Carry-in value
        input [7:0] expected_sum,       // Expected 8-bit sum
        input       expected_dc,        // Expected digit carry (lower nibble)
        input       expected_c,         // Expected carry (upper nibble)
        input       expected_z,         // Expected zero flag
        input [7:0] expected_w,         // Expected W register value
        input       update_w,           // Whether W should be updated
        input [7:0] expected_do,        // Expected DO output
        input       update_do           // Whether DO should be updated
    );
        reg [3:0] lower_a, lower_b, lower_sum;
        reg [3:0] upper_a, upper_b, upper_sum;
        reg [4:0] lower_full, upper_full;
        reg [7:0] y_val;
        reg [7:0] computed_sum;
        reg       computed_dc, computed_c, computed_z;
        
        // Set up operands
        if (use_di) begin
            DI <= a_val;
            KI <= 8'h00;
        end else begin
            KI <= a_val;
            DI <= 8'h00;
        end
        
        // Set W register first if needed
        if (!use_zero) begin
            // We need to set W to b_val first
            // Use a separate operation to load W
            // For now, we'll assume W can be set through appropriate ALU operation
            // We'll handle this in the test sequence
        end
        
        // Compute Y = B or ~B
        if (invert_b)
            y_val = ~b_val;
        else
            y_val = b_val;
        
        // Compute expected results
        lower_a = a_val[3:0];
        lower_b = y_val[3:0];
        lower_full = {1'b0, lower_a} + {1'b0, lower_b} + {4'b0, carry_in};
        lower_sum = lower_full[3:0];
        computed_dc = lower_full[4];
        
        upper_a = a_val[7:4];
        upper_b = y_val[7:4];
        upper_full = {1'b0, upper_a} + {1'b0, upper_b} + {3'b0, computed_dc};
        upper_sum = upper_full[3:0];
        computed_c = upper_full[4];
        
        computed_sum = {upper_sum, lower_sum};
        computed_z = (computed_sum == 8'h00) ? 1'b1 : 1'b0;
        
        // Set ALU_Op for addition
        // ALU_Op[0] = A_Sel (0: KI, 1: DI)
        // ALU_Op[1] = B_Sel (0: W, 1: 0)
        // ALU_Op[2] = B_Inv
        // ALU_Op[3] = C_In
        // ALU_Op[7:4] = LU_Op (0100 for ADD)
        ALU_Op <= {4'h0, 4'h4, carry_in, invert_b, use_zero, use_di};
        
        // Enable clock and write enables
        CE <= 1'b1;
        WE_PSW <= 1'b1;  // Enable flag updates
        
        @(posedge Clk);
        
        // Wait for outputs to settle
        #1;
        
        // Check computed values against expected
        if (computed_sum !== expected_sum) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] Sum mismatch: computed=%h, expected=%h (A=%h, B=%h, Y=%h, Cin=%b, inv=%b)", 
                   computed_sum, expected_sum, a_val, b_val, y_val, carry_in, invert_b);
        end
        
        if (computed_dc !== expected_dc) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] DC mismatch: computed=%b, expected=%b (A[3:0]=%h, Y[3:0]=%h, Cin=%b)", 
                   computed_dc, expected_dc, lower_a, lower_b, carry_in);
        end
        
        if (computed_c !== expected_c) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] C mismatch: computed=%b, expected=%b (A[7:4]=%h, Y[7:4]=%h, DC=%b)", 
                   computed_c, expected_c, upper_a, upper_b, computed_dc);
        end
        
        if (computed_z !== expected_z) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] Z mismatch: computed=%b, expected=%b (sum=%h)", 
                   computed_z, expected_z, computed_sum);
        end
        
        // Check DUT outputs after clock edge
        @(negedge Clk);
        #1;
        
        if (DO !== expected_do) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] DO mismatch: got=%h, expected=%h", DO, expected_do);
        end
        
        if (Z !== expected_z) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] Z flag mismatch: got=%b, expected=%b", Z, expected_z);
        end
        
        if (DC !== expected_dc) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] DC flag mismatch: got=%b, expected=%b", DC, expected_dc);
        end
        
        if (C !== expected_c) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] C flag mismatch: got=%b, expected=%b", C, expected_c);
        end
        
        if (Z_Tst !== expected_z) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] Z_Tst mismatch: got=%b, expected=%b", Z_Tst, expected_z);
        end
        
        CE <= 1'b0;
        WE_PSW <= 1'b0;
    endtask

    // Task to set W register to a known value
    task automatic set_w_register(input [7:0] value);
        // Use an operation that writes to W
        // For simplicity, we'll use a MOV-like operation
        // ALU_Op encoding for W write: need WE_W = 1
        // We'll set ALU_Op to move KI to W
        // ALU_Op[11:8] = 4'b0001 (WE_W enable)
        // ALU_Op[7:4] = 4'b0000 (AND operation, pass through)
        // ALU_Op[0] = 0 (A from KI)
        // ALU_Op[1] = 1 (B = 0)
        // ALU_Op[2] = 1 (invert B to get 0xFF)
        // AND with 0xFF passes A through
        
        KI <= value;
        DI <= 8'h00;
        ALU_Op <= {4'h1, 4'h0, 1'b0, 1'b1, 1'b1, 1'b0};  // WE_W=1, LU_Op=AND, C_In=0, B_Inv=1, B_Sel=1, A_Sel=0
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        
        @(posedge Clk);
        @(negedge Clk);
        
        CE <= 1'b0;
        
        // Verify W was set
        #1;
        if (W !== value) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] Failed to set W register: got=%h, expected=%h", W, value);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b0;
        CE = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        
        // Apply reset
        apply_reset();
        
        $display("Starting REQ_ALU_ADDITION tests...");
        
        // Set W register to known values for tests
        set_w_register(8'h00);
        
        // Test 1: lower_nibble_add - Simple lower nibble addition without carry
        // A=0x02, B=0x03 (W=0x03), no invert, no carry-in
        // Expected: sum=0x05, DC=0, C=0, Z=0
        $display("Test 1: lower_nibble_add");
        set_w_register(8'h03);
        check_addition(
            .a_val(8'h02), .b_val(8'h03), .use_di(1'b0), .use_zero(1'b0),
            .invert_b(1'b0), .carry_in(1'b0),
            .expected_sum(8'h05), .expected_dc(1'b0), .expected_c(1'b0),
            .expected_z(1'b0), .expected_w(8'h03), .update_w(1'b0),
            .expected_do(8'h05), .update_do(1'b1)
        );
        
        // Test 2: lower_nibble_carry - Lower nibble addition with carry out
        // A=0x08, B=0x09 (W=0x09), no invert, no carry-in
        // 8+9=17 (0x11), lower nibble: 8+9=17 -> sum=1, DC=1
        // Expected: sum=0x11, DC=1, C=0, Z=0
        $display("Test 2: lower_nibble_carry");
        set_w_register(8'h09);
        check_addition(
            .a_val(8'h08), .b_val(8'h09), .use_di(1'b0), .use_zero(1'b0),
            .invert_b(1'b0), .carry_in(1'b0),
            .expected_sum(8'h11), .expected_dc(1'b1), .expected_c(1'b0),
            .expected_z(1'b0), .expected_w(8'h09), .update_w(1'b0),
            .expected_do(8'h11), .update_do(1'b1)
        );
        
        // Test 3: upper_nibble_add - Upper nibble addition without carry
        // A=0x20, B=0x30 (W=0x30), no invert, no carry-in
        // Lower: 0+0=0, DC=0
        // Upper: 2+3=5, C=0
        // Expected: sum=0x50, DC=0, C=0, Z=0
        $display("Test 3: upper_nibble_add");
        set_w_register(8'h30);
        check_addition(
            .a_val(8'h20), .b_val(8'h30), .use_di(1'b0), .use_zero(1'b0),
            .invert_b(1'b0), .carry_in(1'b0),
            .expected_sum(8'h50), .expected_dc(1'b0), .expected_c(1'b0),
            .expected_z(1'b0), .expected_w(8'h30), .update_w(1'b0),
            .expected_do(8'h50), .update_do(1'b1)
        );
        
        // Test 4: upper_nibble_carry - Upper nibble addition with carry out
        // A=0x80, B=0x90 (W=0x90), no invert, no carry-in
        // Lower: 0+0=0, DC=0
        // Upper: 8+9=17 -> sum=1, C=1
        // Expected: sum=0x10, DC=0, C=1, Z=0
        $display("Test 4: upper_nibble_carry");
        set_w_register(8'h90);
        check_addition(
            .a_val(8'h80), .b_val(8'h90), .use_di(1'b0), .use_zero(1'b0),
            .invert_b(1'b0), .carry_in(1'b0),
            .expected_sum(8'h10), .expected_dc(1'b0), .expected_c(1'b1),
            .expected_z(1'b0), .expected_w(8'h90), .update_w(1'b0),
            .expected_do(8'h10), .update_do(1'b1)
        );
        
        // Test 5: carry_in_set - Addition with carry-in set
        // A=0x02, B=0x03 (W=0x03), no invert, carry-in=1
        // Lower: 2+3+1=6, DC=0
        // Upper: 0+0+0=0, C=0
        // Expected: sum=0x06, DC=0, C=0, Z=0
        $display("Test 5: carry_in_set");
        set_w_register(8'h03);
        check_addition(
            .a_val(8'h02), .b_val(8'h03), .use_di(1'b0), .use_zero(1'b0),
            .invert_b(1'b0), .carry_in(1'b1),
            .expected_sum(8'h06), .expected_dc(1'b0), .expected_c(1'b0),
            .expected_z(1'b0), .expected_w(8'h03), .update_w(1'b0),
            .expected_do(8'h06), .update_do(1'b1)
        );
        
        // Test 6: carry_in with lower nibble carry propagation
        // A=0x0F, B=0x01 (W=0x01), no invert, carry-in=1
        // Lower: 15+1+1=17 -> sum=1, DC=1
        // Upper: 0+0+1=1, C=0
        // Expected: sum=0x11, DC=1, C=0, Z=0
        $display("Test 6: carry_in with lower nibble carry");
        set_w_register(8'h01);
        check_addition(
            .a_val(8'h0F), .b_val(8'h01), .use_di(1'b0), .use_zero(1'b0),
            .invert_b(1'b0), .carry_in(1'b1),
            .expected_sum(8'h11), .expected_dc(1'b1), .expected_c(1'b0),
            .expected_z(1'b0), .expected_w(8'h01), .update_w(1'b0),
            .expected_do(8'h11), .update_do(1'b1)
        );
        
        // Test 7: Both nibbles produce carry
        // A=0xFF, B=0x01 (W=0x01), no invert, carry-in=0
        // Lower: 15+1=16 -> sum=0, DC=1
        // Upper: 15+0+1=16 -> sum=0, C=1
        // Expected: sum=0x00, DC=1, C=1, Z=1
        $display("Test 7: Both nibbles carry");
        set_w_register(8'h01);
        check_addition(
            .a_val(8'hFF), .b_val(8'h01), .use_di(1'b0), .use_zero(1'b0),
            .invert_b(1'b0), .carry_in(1'b0),
            .expected_sum(8'h00), .expected_dc(1'b1), .expected_c(1'b1),
            .expected_z(1'b1), .expected_w(8'h01), .update_w(1'b0),
            .expected_do(8'h00), .update_do(1'b1)
        );
        
        // Test 8: Addition with B inverted (subtraction-like)
        // A=0x05, B=0x02 (W=0x02), invert B, carry-in=1 (for two's complement)
        // Y = ~0x02 = 0xFD
        // Lower: 5+13+1=19 -> sum=3, DC=1
        // Upper: 0+15+1=16 -> sum=0, C=1
        // Expected: sum=0x03, DC=1, C=1, Z=0
        $display("Test 8: Addition with B inverted");
        set_w_register(8'h02);
        check_addition(
            .a_val(8'h05), .b_val(8'h02), .use_di(1'b0), .use_zero(1'b0),
            .invert_b(1'b1), .carry_in(1'b1),
            .expected_sum(8'h03), .expected_dc(1'b1), .expected_c(1'b1),
            .expected_z(1'b0), .expected_w(8'h02), .update_w(1'b0),
            .expected_do(8'h03), .update_do(1'b1)
        );
        
        // Test 9: Addition with B=0 (use_zero=1)
        // A=0x42, B=0 (use_zero=1), no invert, carry-in=0
        // Expected: sum=0x42, DC=0, C=0, Z=0
        $display("Test 9: Addition with B=0");
        check_addition(
            .a_val(8'h42), .b_val(8'h00), .use_di(1'b0), .use_zero(1'b1),
            .invert_b(1'b0), .carry_in(1'b0),
            .expected_sum(8'h42), .expected_dc(1'b0), .expected_c(1'b0),
            .expected_z(1'b0), .expected_w(8'h02), .update_w(1'b0),
            .expected_do(8'h42), .update_do(1'b1)
        );
        
        // Test 10: Addition with A from DI
        // DI=0x15, B=0x20 (W=0x20), no invert, carry-in=0
        // Expected: sum=0x35, DC=0, C=0, Z=0
        $display("Test 10: Addition with A from DI");
        set_w_register(8'h20);
        check_addition(
            .a_val(8'h15), .b_val(8'h20), .use_di(1'b1), .use_zero(1'b0),
            .invert_b(1'b0), .carry_in(1'b0),
            .expected_sum(8'h35), .expected_dc(1'b0), .expected_c(1'b0),
            .expected_z(1'b0), .expected_w(8'h20), .update_w(1'b0),
            .expected_do(8'h35), .update_do(1'b1)
        );
        
        // Test 11: Maximum values with carry-in
        // A=0xFF, B=0xFF (W=0xFF), no invert, carry-in=1
        // Lower: 15+15+1=31 -> sum=15, DC=1
        // Upper: 15+15+1=31 -> sum=15, C=1
        // Expected: sum=0xFF, DC=1, C=1, Z=0
        $display("Test 11: Maximum values with carry-in");
        set_w_register(8'hFF);
        check_addition(
            .a_val(8'hFF), .b_val(8'hFF), .use_di(1'b0), .use_zero(1'b0),
            .invert_b(1'b0), .carry_in(1'b1),
            .expected_sum(8'hFF), .expected_dc(1'b1), .expected_c(1'b1),
            .expected_z(1'b0), .expected_w(8'hFF), .update_w(1'b0),
            .expected_do(8'hFF), .update_do(1'b1)
        );
        
        // Test 12: Zero result with no carry
        // A=0x00, B=0x00 (W=0x00), no invert, carry-in=0
        // Expected: sum=0x00, DC=0, C=0, Z=1
        $display("Test 12: Zero result");
        set_w_register(8'h00);
        check_addition(
            .a_val(8'h00), .b_val(8'h00), .use_di(1'b0), .use_zero(1'b0),
            .invert_b(1'b0), .carry_in(1'b0),
            .expected_sum(8'h00), .expected_dc(1'b0), .expected_c(1'b0),
            .expected_z(1'b1), .expected_w(8'h00), .update_w(1'b0),
            .expected_do(8'h00), .update_do(1'b1)
        );
        
        // Test 13: Lower nibble boundary test
        // A=0x0F, B=0x00 (W=0x00), no invert, carry-in=0
        // Expected: sum=0x0F, DC=0, C=0, Z=0
        $display("Test 13: Lower nibble boundary");
        set_w_register(8'h00);
        check_addition(
            .a_val(8'h0F), .b_val(8'h00), .use_di(1'b0), .use_zero(1'b0),
            .invert_b(1'b0), .carry_in(1'b0),
            .expected_sum(8'h0F), .expected_dc(1'b0), .expected_c(1'b0),
            .expected_z(1'b0), .expected_w(8'h00), .update_w(1'b0),
            .expected_do(8'h0F), .update_do(1'b1)
        );
        
        // Test 14: Upper nibble boundary test
        // A=0xF0, B=0x00 (W=0x00), no invert, carry-in=0
        // Expected: sum=0xF0, DC=0, C=0, Z=0
        $display("Test 14: Upper nibble boundary");
        set_w_register(8'h00);
        check_addition(
            .a_val(8'hF0), .b_val(8'h00), .use_di(1'b0), .use_zero(1'b0),
            .invert_b(1'b0), .carry_in(1'b0),
            .expected_sum(8'hF0), .expected_dc(1'b0), .expected_c(1'b0),
            .expected_z(1'b0), .expected_w(8'h00), .update_w(1'b0),
            .expected_do(8'hF0), .update_do(1'b1)
        );
        
        // Test 15: Carry chain through both nibbles
        // A=0x0F, B=0x01 (W=0x01), no invert, carry-in=0
        // Lower: 15+1=16 -> sum=0, DC=1
        // Upper: 0+0+1=1 -> sum=1, C=0
        // Expected: sum=0x10, DC=1, C=0, Z=0
        $display("Test 15: Carry chain through nibbles");
        set_w_register(8'h01);
        check_addition(
            .a_val(8'h0F), .b_val(8'h01), .use_di(1'b0), .use_zero(1'b0),
            .invert_b(1'b0), .carry_in(1'b0),
            .expected_sum(8'h10), .expected_dc(1'b1), .expected_c(1'b0),
            .expected_z(1'b0), .expected_w(8'h01), .update_w(1'b0),
            .expected_do(8'h10), .update_do(1'b1)
        );
        
        $display("PASS: [REQ_ALU_ADDITION]");
        $finish;
    end

endmodule
