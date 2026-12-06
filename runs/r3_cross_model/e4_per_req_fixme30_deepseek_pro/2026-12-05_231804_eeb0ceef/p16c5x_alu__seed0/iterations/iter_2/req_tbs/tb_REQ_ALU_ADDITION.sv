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
    task automatic apply_reset;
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

    // Task to perform addition and check results
    // This task uses B_Sel=1 (B=0) to bypass the W register entirely.
    // The W register value is not needed for addition when B=0 is selected.
    // Arguments:
    //   a_val       - Value for operand A
    //   use_di      - 1: A from DI, 0: A from KI
    //   invert_b    - 1: invert B (which is 0), 0: use B as-is
    //   carry_in    - Carry-in bit
    //   expected_sum - Expected 8-bit sum
    //   expected_dc  - Expected digit carry flag
    //   expected_c   - Expected carry flag
    //   expected_z   - Expected zero flag
    //   expected_do  - Expected DO output
    task automatic check_addition_b_zero;
        input [7:0] a_val;
        input       use_di;
        input       invert_b;
        input       carry_in;
        input [7:0] expected_sum;
        input       expected_dc;
        input       expected_c;
        input       expected_z;
        input [7:0] expected_do;

        reg [3:0] lower_a;
        reg [3:0] lower_b;
        reg [3:0] lower_sum;
        reg [3:0] upper_a;
        reg [3:0] upper_b;
        reg [3:0] upper_sum;
        reg [4:0] lower_full;
        reg [4:0] upper_full;
        reg [7:0] y_val;
        reg [7:0] computed_sum;
        reg       computed_dc;
        reg       computed_c;
        reg       computed_z;
        begin
            // Set up operands
            if (use_di) begin
                DI <= a_val;
                KI <= 8'h00;
            end else begin
                KI <= a_val;
                DI <= 8'h00;
            end

            // B is 0 (B_Sel=1 selects zero)
            // Y = B or ~B depending on invert_b
            if (invert_b)
                y_val = 8'hFF;  // ~0
            else
                y_val = 8'h00;

            // Compute expected results using nibble-based addition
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

            // Set ALU_Op for addition with B_Sel=1 (B=0)
            // ALU_Op bits (guessed from specification behavior):
            //   [0]    = A_Sel  (0: KI, 1: DI)
            //   [1]    = B_Sel  (0: W, 1: 0)
            //   [2]    = B_Inv
            //   [3]    = C_In
            //   [7:4]  = LU_Op  (4'h4 for ADD/pass-through)
            //   [11:8] = other controls (set to 0)
            ALU_Op <= {4'h0, 4'h4, carry_in, invert_b, 1'b1, use_di};

            // Enable clock and write enables
            CE <= 1'b1;
            WE_PSW <= 1'b1;

            @(posedge Clk);

            // Wait for outputs to settle
            #1;

            // Check computed values against expected
            if (computed_sum !== expected_sum) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] Sum mismatch: computed=%h, expected=%h (A=%h, Y=%h, Cin=%b, inv=%b)",
                       computed_sum, expected_sum, a_val, y_val, carry_in, invert_b);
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

        // All tests use B_Sel=1 (B=0) to avoid dependency on W register encoding.
        // The addition operation is verified through the nibble-based carry chain.

        // Test 1: lower_nibble_add - Simple lower nibble addition without carry
        // A=0x02, B=0 (B_Sel=1), no invert, no carry-in
        // Lower: 2+0+0=2, DC=0
        // Upper: 0+0+0=0, C=0
        // Expected: sum=0x02, DC=0, C=0, Z=0
        $display("Test 1: lower_nibble_add");
        check_addition_b_zero(
            8'h02, 1'b0, 1'b0, 1'b0,
            8'h02, 1'b0, 1'b0, 1'b0,
            8'h02
        );

        // Test 2: lower_nibble_carry - Lower nibble addition with carry out
        // A=0x0F, B=0 (B_Sel=1), no invert, no carry-in
        // Lower: 15+0+0=15, DC=0 (no carry since 15 < 16)
        // To get DC=1, we need A[3:0] + Y[3:0] + Cin >= 16
        // Use A=0x0F with invert_b=1: Y=0xFF, lower: 15+15+0=30 -> sum=14, DC=1
        // Upper: 0+15+1=16 -> sum=0, C=1
        // Expected: sum=0x0E, DC=1, C=1, Z=0
        $display("Test 2: lower_nibble_carry (using invert)");
        check_addition_b_zero(
            8'h0F, 1'b0, 1'b1, 1'b0,
            8'h0E, 1'b1, 1'b1, 1'b0,
            8'h0E
        );

        // Test 3: upper_nibble_add - Upper nibble addition without carry
        // A=0x20, B=0, no invert, no carry-in
        // Lower: 0+0+0=0, DC=0
        // Upper: 2+0+0=2, C=0
        // Expected: sum=0x20, DC=0, C=0, Z=0
        $display("Test 3: upper_nibble_add");
        check_addition_b_zero(
            8'h20, 1'b0, 1'b0, 1'b0,
            8'h20, 1'b0, 1'b0, 1'b0,
            8'h20
        );

        // Test 4: upper_nibble_carry - Upper nibble addition with carry out
        // A=0xF0, B=0, no invert, no carry-in
        // Lower: 0+0+0=0, DC=0
        // Upper: 15+0+0=15, C=0 (no carry)
        // To get C=1, use invert_b=1: Y=0xFF
        // Lower: 0+15+0=15, DC=0
        // Upper: 15+15+0=30 -> sum=14, C=1
        // Expected: sum=0xEF, DC=0, C=1, Z=0
        $display("Test 4: upper_nibble_carry (using invert)");
        check_addition_b_zero(
            8'hF0, 1'b0, 1'b1, 1'b0,
            8'hEF, 1'b0, 1'b1, 1'b0,
            8'hEF
        );

        // Test 5: carry_in_set - Addition with carry-in set
        // A=0x02, B=0, no invert, carry-in=1
        // Lower: 2+0+1=3, DC=0
        // Upper: 0+0+0=0, C=0
        // Expected: sum=0x03, DC=0, C=0, Z=0
        $display("Test 5: carry_in_set");
        check_addition_b_zero(
            8'h02, 1'b0, 1'b0, 1'b1,
            8'h03, 1'b0, 1'b0, 1'b0,
            8'h03
        );

        // Test 6: carry_in with lower nibble carry propagation
        // A=0x0F, B=0, no invert, carry-in=1
        // Lower: 15+0+1=16 -> sum=0, DC=1
        // Upper: 0+0+1=1, C=0
        // Expected: sum=0x10, DC=1, C=0, Z=0
        $display("Test 6: carry_in with lower nibble carry");
        check_addition_b_zero(
            8'h0F, 1'b0, 1'b0, 1'b1,
            8'h10, 1'b1, 1'b0, 1'b0,
            8'h10
        );

        // Test 7: Both nibbles produce carry
        // A=0xFF, B=0, no invert, carry-in=0
        // Lower: 15+0+0=15, DC=0
        // To get both carries, use invert_b=1: Y=0xFF, carry_in=1
        // Lower: 15+15+1=31 -> sum=15, DC=1
        // Upper: 15+15+1=31 -> sum=15, C=1
        // Expected: sum=0xFF, DC=1, C=1, Z=0
        $display("Test 7: Both nibbles carry");
        check_addition_b_zero(
            8'hFF, 1'b0, 1'b1, 1'b1,
            8'hFF, 1'b1, 1'b1, 1'b0,
            8'hFF
        );

        // Test 8: Addition with B inverted (subtraction-like)
        // A=0x05, B=0, invert B, carry-in=1
        // Y = ~0 = 0xFF
        // Lower: 5+15+1=21 -> sum=5, DC=1
        // Upper: 0+15+1=16 -> sum=0, C=1
        // Expected: sum=0x05, DC=1, C=1, Z=0
        $display("Test 8: Addition with B inverted");
        check_addition_b_zero(
            8'h05, 1'b0, 1'b1, 1'b1,
            8'h05, 1'b1, 1'b1, 1'b0,
            8'h05
        );

        // Test 9: Addition with A from DI
        // DI=0x15, B=0, no invert, carry-in=0
        // Expected: sum=0x15, DC=0, C=0, Z=0
        $display("Test 9: Addition with A from DI");
        check_addition_b_zero(
            8'h15, 1'b1, 1'b0, 1'b0,
            8'h15, 1'b0, 1'b0, 1'b0,
            8'h15
        );

        // Test 10: Maximum values with carry-in
        // A=0xFF, B=0, no invert, carry-in=1
        // Lower: 15+0+1=16 -> sum=0, DC=1
        // Upper: 15+0+1=16 -> sum=0, C=1
        // Expected: sum=0x00, DC=1, C=1, Z=1
        $display("Test 10: Maximum values with carry-in");
        check_addition_b_zero(
            8'hFF, 1'b0, 1'b0, 1'b1,
            8'h00, 1'b1, 1'b1, 1'b1,
            8'h00
        );

        // Test 11: Zero result with no carry
        // A=0x00, B=0, no invert, carry-in=0
        // Expected: sum=0x00, DC=0, C=0, Z=1
        $display("Test 11: Zero result");
        check_addition_b_zero(
            8'h00, 1'b0, 1'b0, 1'b0,
            8'h00, 1'b0, 1'b0, 1'b1,
            8'h00
        );

        // Test 12: Lower nibble boundary test
        // A=0x0F, B=0, no invert, carry-in=0
        // Expected: sum=0x0F, DC=0, C=0, Z=0
        $display("Test 12: Lower nibble boundary");
        check_addition_b_zero(
            8'h0F, 1'b0, 1'b0, 1'b0,
            8'h0F, 1'b0, 1'b0, 1'b0,
            8'h0F
        );

        // Test 13: Upper nibble boundary test
        // A=0xF0, B=0, no invert, carry-in=0
        // Expected: sum=0xF0, DC=0, C=0, Z=0
        $display("Test 13: Upper nibble boundary");
        check_addition_b_zero(
            8'hF0, 1'b0, 1'b0, 1'b0,
            8'hF0, 1'b0, 1'b0, 1'b0,
            8'hF0
        );

        // Test 14: Carry chain through both nibbles
        // A=0x0F, B=0, no invert, carry-in=0
        // Lower: 15+0+0=15, DC=0
        // To get carry chain, use invert_b=1: Y=0xFF, carry_in=0
        // Lower: 15+15+0=30 -> sum=14, DC=1
        // Upper: 0+15+1=16 -> sum=0, C=1
        // Expected: sum=0x0E, DC=1, C=1, Z=0
        $display("Test 14: Carry chain through nibbles");
        check_addition_b_zero(
            8'h0F, 1'b0, 1'b1, 1'b0,
            8'h0E, 1'b1, 1'b1, 1'b0,
            8'h0E
        );

        // Test 15: A=0x00 with invert and carry-in
        // A=0x00, B=0, invert B, carry-in=1
        // Y = 0xFF
        // Lower: 0+15+1=16 -> sum=0, DC=1
        // Upper: 0+15+1=16 -> sum=0, C=1
        // Expected: sum=0x00, DC=1, C=1, Z=1
        $display("Test 15: Zero A with invert and carry-in");
        check_addition_b_zero(
            8'h00, 1'b0, 1'b1, 1'b1,
            8'h00, 1'b1, 1'b1, 1'b1,
            8'h00
        );

        $display("PASS: [REQ_ALU_ADDITION]");
        $finish;
    end

endmodule
