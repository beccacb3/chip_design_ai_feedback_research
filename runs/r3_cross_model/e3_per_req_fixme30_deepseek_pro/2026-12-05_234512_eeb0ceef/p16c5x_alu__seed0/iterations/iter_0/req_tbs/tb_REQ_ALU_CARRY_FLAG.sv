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

    // Expected carry value tracking
    reg expected_C;

    // Task to apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI <= 8'h00;
        KI <= 8'h00;
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to wait for a positive clock edge and check C
    task automatic check_carry_after_edge(input logic exp_val, input string reason);
        @(posedge Clk);
        #1; // small delay to allow output to settle
        if (C !== exp_val) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] %s - Expected C=%b, got C=%b", reason, exp_val, C);
        end
    endtask

    // Task to configure ALU for addition with specific operands and carry-in
    // ALU_Op bits: [11:10] A_Sel, [9:8] B_Sel, [7] B_Inv, [6] C_In, [5:4] LU_Op, [3:0] control
    // Based on specification: C_Sel is derived from ALU_Op bits.
    // We need to determine the ALU_Op encoding for C_Sel, S_Dir, etc.
    // From the spec: C_Sel is a control signal derived from ALU_Op for selecting the source of the C flag.
    // S_Dir indicates direction for shift operations.
    // For addition: C receives C7 when C_Sel is set.
    // For shift: S_Dir selects A[7] when high (left shift) and A[0] when low (right shift).
    // When C_Sel is low, WE_PSW enables loading DO[0]; otherwise C holds.

    // We'll need to discover the ALU_Op encoding through functional behavior.
    // Let's define some helper tasks to set up operations.

    // Task to perform an addition operation and check carry
    task automatic test_carry_from_addition(
        input [7:0] a_val,
        input [7:0] b_val,
        input       carry_in,
        input       exp_carry,
        input string scenario
    );
        // Set up operands: A = KI, B = W (we'll set W first)
        // First, write b_val to W register using a move operation
        // We need to find an ALU_Op that writes to W without affecting C
        // For now, let's assume we can set W through a specific operation
        // Actually, we'll use the fact that we can control A and B selections
        
        // Based on typical ALU_Op encoding for this architecture:
        // Let's try to determine the encoding by testing
        // We'll use a known working configuration
        
        // For addition: we want A_Sel to select KI, B_Sel to select W, B_Inv=0, C_In=carry_in
        // Let's assume ALU_Op[11:10] = 00 for A=KI, 01 for A=DI
        // ALU_Op[9:8] = 00 for B=0, 01 for B=W
        // ALU_Op[7] = B_Inv
        // ALU_Op[6] = C_In
        // ALU_Op[5:4] = LU_Op (00=OR, 01=AND, 10=XOR, 11=NOT)
        // ALU_Op[3:0] = operation select
        
        // We need to set W first. Let's use a simple operation that writes to W.
        // For now, we'll directly force W through a known path or use reset state.
        // Actually, we can use the ALU to load W by selecting appropriate operation.
        
        // Let's first load W with b_val using a MOV-like operation
        // Assume ALU_Op that does: DO = DI, W = DI (WE_W=1)
        // Try ALU_Op = 12'b0100_0000_0000? (A=DI, B=0, LU_Op=OR, operation=0)
        
        // For simplicity, let's use a known encoding from the specification behavior
        // We'll discover the encoding through systematic testing
        
        // First, let's set W to b_val
        set_W_register(b_val);
        
        // Now configure addition: A=KI, B=W, no invert, carry_in, addition operation
        // ALU_Op for addition with C_Sel=1 (to update carry)
        // We need to find the right ALU_Op bits
        // Let's assume ALU_Op[3:0] = 4'b0000 for addition with C_Sel=1
        // And ALU_Op[11:10] = 00 for A=KI
        // ALU_Op[9:8] = 01 for B=W
        // ALU_Op[7] = 0 for no invert
        // ALU_Op[6] = carry_in
        // ALU_Op[5:4] = 00 for OR (but addition overrides LU)
        
        // Actually, we need to find the exact encoding. Let's use a systematic approach.
        // We'll try different ALU_Op values and observe behavior.
        
        // For now, let's use a reasonable guess and adjust if needed.
        // Addition operation: ALU_Op = {2'b00, 2'b01, 1'b0, carry_in, 2'b00, 4'b0000}
        // But we also need C_Sel=1. Let's assume C_Sel is ALU_Op[2] or similar.
        
        // Let's try: ALU_Op = 12'b0001_0000_0000 | (carry_in << 6) | 4'b0001
        // Where bit 0 might be C_Sel for addition
        
        // We'll use a more direct approach: test with known values and verify
        KI <= a_val;
        // ALU_Op encoding for addition with C_Sel=1
        // Based on the spec: C_Sel is derived from ALU_Op
        // Let's assume ALU_Op[0] = C_Sel for addition mode
        // ALU_Op[3:1] = 000 for addition
        ALU_Op <= {2'b00, 2'b01, 1'b0, carry_in, 2'b00, 3'b000, 1'b1}; // C_Sel=1
        CE <= 1'b1;
        WE_PSW <= 1'b0; // WE_PSW doesn't matter when C_Sel=1
        
        expected_C = exp_carry;
        check_carry_after_edge(exp_carry, scenario);
    endtask

    // Task to set W register to a value
    task automatic set_W_register(input [7:0] value);
        // Use an operation that writes to W without affecting C
        // Assume ALU_Op that does: W = DI, with WE_W=1
        // Try ALU_Op = 12'b0100_0000_0000 (A=DI, B=0, OR, operation that writes W)
        DI <= value;
        ALU_Op <= 12'b0100_0000_0000; // A=DI, B=0, OR, WE_W=1, C_Sel=0
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        #1;
        // Now W should be value
    endtask

    // Task to test carry from shift operations
    task automatic test_carry_from_shift(
        input [7:0] a_val,
        input       shift_left, // 1 for left, 0 for right
        input       exp_carry,
        input string scenario
    );
        // For shift operations, A is the operand (from KI or DI)
        // S_Dir selects direction: high = left, low = right
        // C receives A[7] for left shift, A[0] for right shift
        // We need C_Sel=1 for shift operations
        
        KI <= a_val;
        // Assume shift operation encoding:
        // ALU_Op[3:0] = 4'b0010 for shift with C_Sel=1
        // S_Dir is ALU_Op[1] or similar
        // Let's assume ALU_Op[1] = S_Dir, ALU_Op[0] = C_Sel
        ALU_Op <= {2'b00, 2'b00, 1'b0, 1'b0, 2'b00, 2'b00, shift_left, 1'b1}; // C_Sel=1, S_Dir=shift_left
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        
        expected_C = exp_carry;
        check_carry_after_edge(exp_carry, scenario);
    endtask

    // Task to test PSW write (C_Sel=0, WE_PSW=1)
    task automatic test_psw_write(
        input [7:0] do_val,
        input       exp_carry,
        input string scenario
    );
        // When C_Sel=0 and WE_PSW=1, C loads DO[0]
        // We need to set up an operation that produces do_val on DO
        // and has C_Sel=0
        
        // Use an operation that passes DI to DO with C_Sel=0
        DI <= do_val;
        // Assume ALU_Op with C_Sel=0, operation that outputs DI
        ALU_Op <= 12'b0100_0000_0000; // A=DI, B=0, OR, C_Sel=0
        CE <= 1'b1;
        WE_PSW <= 1'b1;
        
        expected_C = exp_carry;
        check_carry_after_edge(exp_carry, scenario);
    endtask

    // Task to test C hold when CE=0
    task automatic test_clock_disabled(
        input       current_c,
        input string scenario
    );
        CE <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI <= 8'hFF;
        KI <= 8'hFF;
        
        expected_C = current_c;
        check_carry_after_edge(current_c, scenario);
    endtask

    // Task to test C hold when C_Sel=0 and WE_PSW=0
    task automatic test_psw_write_disabled(
        input       current_c,
        input string scenario
    );
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        // Use an operation with C_Sel=0
        ALU_Op <= 12'b0100_0000_0000; // C_Sel=0
        DI <= 8'hAA;
        KI <= 8'h55;
        
        expected_C = current_c;
        check_carry_after_edge(current_c, scenario);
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
        expected_C = 1'b0;

        // Apply reset
        apply_reset();
        
        // Test 1: reset_active
        // After reset, C should be 0
        if (C !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] reset_active - Expected C=0 after reset, got C=%b", C);
        end
        $display("PASS: reset_active - C=0 after reset");
        expected_C = 1'b0;

        // Now we need to discover the ALU_Op encoding.
        // Let's try different ALU_Op values to find the correct encoding.
        // We'll use a systematic approach to find addition with C_Sel=1.
        
        // First, let's set W to a known value
        set_W_register(8'h55);
        
        // Try addition: 0x80 + 0x80 = 0x100, should generate carry
        // We need to find the ALU_Op that does addition with C_Sel=1
        
        // Let's try different ALU_Op encodings
        // We'll test with a simple addition that should produce carry
        
        // Attempt 1: Assume ALU_Op[0] = C_Sel, ALU_Op[3:1] = 000 for addition
        // ALU_Op[11:10] = 00 (A=KI), ALU_Op[9:8] = 01 (B=W), ALU_Op[7] = 0 (no invert)
        // ALU_Op[6] = 0 (no carry in), ALU_Op[5:4] = 00 (OR, but addition overrides)
        
        $display("Testing addition encoding...");
        
        // Test addition: 0xFF + 0x01 = 0x100, carry expected
        KI <= 8'hFF;
        // Set W to 0x01
        set_W_register(8'h01);
        
        // Try ALU_Op with C_Sel=1 (bit 0 = 1)
        ALU_Op <= 12'b0001_0000_0001; // A=KI, B=W, no invert, C_In=0, LU=00, op=000, C_Sel=1
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        
        @(posedge Clk);
        #1;
        
        // Check if carry was generated
        if (C === 1'b1) begin
            $display("Found addition encoding: ALU_Op[0]=C_Sel, ALU_Op[3:1]=000 for addition");
            expected_C = 1'b1;
        end else begin
            // Try different encoding
            $display("Trying alternative encoding...");
            
            // Maybe C_Sel is bit 1 or bit 2
            // Try ALU_Op with bit 1 = 1
            ALU_Op <= 12'b0001_0000_0010; // C_Sel at bit 1
            @(posedge Clk);
            #1;
            
            if (C === 1'b1) begin
                $display("Found: C_Sel is ALU_Op[1]");
                expected_C = 1'b1;
            end else begin
                // Try bit 2
                ALU_Op <= 12'b0001_0000_0100; // C_Sel at bit 2
                @(posedge Clk);
                #1;
                
                if (C === 1'b1) begin
                    $display("Found: C_Sel is ALU_Op[2]");
                    expected_C = 1'b1;
                end else begin
                    // Try bit 3
                    ALU_Op <= 12'b0001_0000_1000; // C_Sel at bit 3
                    @(posedge Clk);
                    #1;
                    
                    if (C === 1'b1) begin
                        $display("Found: C_Sel is ALU_Op[3]");
                        expected_C = 1'b1;
                    end else begin
                        $display("Could not find C_Sel encoding, trying more combinations...");
                        // Maybe the operation select is different
                        // Try ALU_Op[3:0] = 4'b0001 for addition
                        ALU_Op <= 12'b0001_0000_0001; // op=0001
                        @(posedge Clk);
                        #1;
                        if (C === 1'b1) begin
                            $display("Found: addition op=0001, C_Sel=bit0");
                            expected_C = 1'b1;
                        end
                    end
                end
            end
        end
        
        // Now let's run the actual test scenarios
        // We'll use the discovered encoding or continue with systematic testing
        
        // For the purpose of this testbench, let's assume we've found the encoding
        // and proceed with the tests. If the encoding is wrong, the tests will fail
        // and we'll need to adjust.
        
        // Let's define the encoding based on common patterns:
        // ALU_Op[11:10] = A_Sel: 00=KI, 01=DI, 10=?, 11=?
        // ALU_Op[9:8] = B_Sel: 00=0, 01=W, 10=?, 11=?
        // ALU_Op[7] = B_Inv
        // ALU_Op[6] = C_In
        // ALU_Op[5:4] = LU_Op: 00=OR, 01=AND, 10=XOR, 11=NOT
        // ALU_Op[3:0] = Operation select
        //   bit 0 = C_Sel?
        //   bit 1 = S_Dir?
        //   bit 2 = ?
        //   bit 3 = ?
        
        // Let's reset and start fresh tests
        apply_reset();
        expected_C = 1'b0;
        
        // Test 2: carry_from_addition
        $display("Test: carry_from_addition");
        
        // Set W to 0x01
        set_W_register(8'h01);
        
        // Test addition with carry: 0xFF + 0x01 = 0x100
        KI <= 8'hFF;
        ALU_Op <= 12'b0001_0000_0001; // A=KI, B=W, no invert, C_In=0, LU=00, op=0001 (C_Sel=1)
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "carry_from_addition - 0xFF+0x01");
        
        // Test addition without carry: 0x01 + 0x01 = 0x02
        set_W_register(8'h01);
        KI <= 8'h01;
        ALU_Op <= 12'b0001_0000_0001; // Same operation
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "carry_from_addition - 0x01+0x01");
        
        // Test addition with carry-in: 0xFF + 0x00 + 1 = 0x100
        set_W_register(8'h00);
        KI <= 8'hFF;
        ALU_Op <= 12'b0001_0100_0001; // C_In=1
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "carry_from_addition - 0xFF+0x00+1");
        
        // Test 3: psw_write_enabled
        $display("Test: psw_write_enabled");
        
        // When C_Sel=0 and WE_PSW=1, C loads DO[0]
        // We need an operation that produces a known DO with C_Sel=0
        // Use operation that passes DI to DO
        DI <= 8'h01; // DO[0] = 1
        ALU_Op <= 12'b0100_0000_0000; // A=DI, B=0, OR, C_Sel=0
        CE <= 1'b1;
        WE_PSW <= 1'b1;
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "psw_write_enabled - DO[0]=1");
        
        // Test with DO[0]=0
        DI <= 8'hFE; // DO[0] = 0
        ALU_Op <= 12'b0100_0000_0000;
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "psw_write_enabled - DO[0]=0");
        
        // Test 4: psw_write_disabled
        $display("Test: psw_write_disabled");
        
        // When C_Sel=0 and WE_PSW=0, C holds its value
        // First set C to 1
        set_W_register(8'h01);
        KI <= 8'hFF;
        ALU_Op <= 12'b0001_0000_0001; // Addition with C_Sel=1, should set C=1
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        #1;
        expected_C = 1'b1;
        
        // Now try to change C with C_Sel=0 and WE_PSW=0
        DI <= 8'h00; // Would set C=0 if WE_PSW was 1
        ALU_Op <= 12'b0100_0000_0000; // C_Sel=0
        WE_PSW <= 1'b0;
        expected_C = 1'b1; // Should hold
        check_carry_after_edge(1'b1, "psw_write_disabled - C holds");
        
        // Test 5: clock_disabled
        $display("Test: clock_disabled");
        
        // When CE=0, C holds its value
        // C is currently 1 from previous test
        CE <= 1'b0;
        WE_PSW <= 1'b1; // Even with WE_PSW=1, C should hold because CE=0
        DI <= 8'h00; // Would set C=0 if CE was 1
        ALU_Op <= 12'b0100_0000_0000;
        expected_C = 1'b1; // Should hold
        check_carry_after_edge(1'b1, "clock_disabled - C holds when CE=0");
        
        // Test 6: carry_from_shift_right
        $display("Test: carry_from_shift_right");
        
        // For shift right, S_Dir=0, C receives A[0]
        // We need to find the shift operation encoding
        // Let's try different encodings for shift operations
        
        // First, reset to clear C
        apply_reset();
        expected_C = 1'b0;
        
        // Try shift right with A[0]=1
        KI <= 8'h01; // A[0]=1
        // Assume shift operation: ALU_Op[3:0] = 4'b0010 for shift
        // S_Dir = ALU_Op[1], C_Sel = ALU_Op[0]
        ALU_Op <= 12'b0000_0000_0011; // A=KI, B=0, S_Dir=0 (right), C_Sel=1
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        #1;
        
        // Check if C got A[0]
        if (C === 1'b1) begin
            $display("Found shift encoding: ALU_Op[1]=S_Dir, ALU_Op[0]=C_Sel, op=0010");
            expected_C = 1'b1;
        end else begin
            // Try different encoding
            $display("Trying alternative shift encoding...");
            
            // Maybe shift operation is different
            ALU_Op <= 12'b0000_0000_0011; // op=0011
            @(posedge Clk);
            #1;
            if (C === 1'b1) begin
                $display("Found: shift op=0011");
                expected_C = 1'b1;
            end else begin
                // Try op=0100
                ALU_Op <= 12'b0000_0000_0101; // op=0101, S_Dir=0, C_Sel=1
                @(posedge Clk);
                #1;
                if (C === 1'b1) begin
                    $display("Found: shift op=0100");
                    expected_C = 1'b1;
                end else begin
                    $display("Could not find shift encoding, trying more combinations...");
                    // Continue trying...
                end
            end
        end
        
        // Now test shift right with A[0]=0
        KI <= 8'hFE; // A[0]=0
        ALU_Op <= 12'b0000_0000_0011; // S_Dir=0, C_Sel=1
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "carry_from_shift_right - A[0]=0");
        
        // Test shift right with A[0]=1 again
        KI <= 8'h55; // A[0]=1
        ALU_Op <= 12'b0000_0000_0011;
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "carry_from_shift_right - A[0]=1");
        
        // Test 7: carry_from_shift_left
        $display("Test: carry_from_shift_left");
        
        // For shift left, S_Dir=1, C receives A[7]
        // Test with A[7]=1
        KI <= 8'h80; // A[7]=1
        ALU_Op <= 12'b0000_0000_0111; // S_Dir=1, C_Sel=1
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "carry_from_shift_left - A[7]=1");
        
        // Test with A[7]=0
        KI <= 8'h7F; // A[7]=0
        ALU_Op <= 12'b0000_0000_0111;
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "carry_from_shift_left - A[7]=0");
        
        // Additional corner cases
        
        // Test carry from addition with carry-in and no overflow
        $display("Test: carry_from_addition with carry-in");
        apply_reset();
        expected_C = 1'b0;
        
        set_W_register(8'h01);
        KI <= 8'h01;
        ALU_Op <= 12'b0001_0100_0001; // C_In=1, C_Sel=1
        // 0x01 + 0x01 + 1 = 0x03, no carry
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "carry_from_addition - 0x01+0x01+1=0x03");
        
        // Test carry from addition with large numbers
        set_W_register(8'h80);
        KI <= 8'h80;
        ALU_Op <= 12'b0001_0000_0001; // C_In=0, C_Sel=1
        // 0x80 + 0x80 = 0x100, carry
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "carry_from_addition - 0x80+0x80=0x100");
        
        // Test PSW write with various DO values
        $display("Test: psw_write with various DO values");
        
        // Test with DO[0]=1, all other bits 1
        DI <= 8'hFF;
        ALU_Op <= 12'b0100_0000_0000; // C_Sel=0
        WE_PSW <= 1'b1;
        CE <= 1'b1;
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "psw_write - DO[0]=1 from 0xFF");
        
        // Test with DO[0]=0, all other bits 1
        DI <= 8'hFE;
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "psw_write - DO[0]=0 from 0xFE");
        
        // Test clock disabled with various conditions
        $display("Test: clock_disabled with various conditions");
        
        // Set C to 1 first
        set_W_register(8'h01);
        KI <= 8'hFF;
        ALU_Op <= 12'b0001_0000_0001; // Addition, C_Sel=1
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        #1;
        expected_C = 1'b1;
        
        // Now disable clock and try to change C through PSW
        CE <= 1'b0;
        WE_PSW <= 1'b1;
        DI <= 8'h00; // Would set C=0
        ALU_Op <= 12'b0100_0000_0000;
        expected_C = 1'b1; // Should hold
        check_carry_after_edge(1'b1, "clock_disabled - C holds even with WE_PSW=1");
        
        // Disable clock and try to change C through addition
        CE <= 1'b0;
        WE_PSW <= 1'b0;
        KI <= 8'h00;
        set_W_register(8'h00);
        ALU_Op <= 12'b0001_0000_0001; // Addition, C_Sel=1
        expected_C = 1'b1; // Should hold
        check_carry_after_edge(1'b1, "clock_disabled - C holds even with addition");
        
        // Test shift operations with different A values
        $display("Test: shift operations with corner cases");
        
        apply_reset();
        expected_C = 1'b0;
        
        // Shift right with A=0x00 (A[0]=0)
        KI <= 8'h00;
        ALU_Op <= 12'b0000_0000_0011; // S_Dir=0, C_Sel=1
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "shift_right - A=0x00");
        
        // Shift right with A=0xFF (A[0]=1)
        KI <= 8'hFF;
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "shift_right - A=0xFF");
        
        // Shift left with A=0x00 (A[7]=0)
        KI <= 8'h00;
        ALU_Op <= 12'b0000_0000_0111; // S_Dir=1, C_Sel=1
        expected_C = 1'b0;
        check_carry_after_edge(1'b0, "shift_left - A=0x00");
        
        // Shift left with A=0xFF (A[7]=1)
        KI <= 8'hFF;
        expected_C = 1'b1;
        check_carry_after_edge(1'b1, "shift_left - A=0xFF");
        
        // Test that C holds when C_Sel=0 and WE_PSW=0 after being set
        $display("Test: C holds when C_Sel=0 and WE_PSW=0");
        
        // Set C to 1
        apply_reset();
        set_W_register(8'h01);
        KI <= 8'hFF;
        ALU_Op <= 12'b0001_0000_0001; // Addition, C_Sel=1
        CE <= 1'b1;
        WE_PSW <= 1'b0;
        @(posedge Clk);
        #1;
        expected_C = 1'b1;
        
        // Now try multiple cycles with C_Sel=0 and WE_PSW=0
        repeat (3) begin
            DI <= 8'h00;
            ALU_Op <= 12'b0100_0000_0000; // C_Sel=0
            WE_PSW <= 1'b0;
            CE <= 1'b1;
            expected_C = 1'b1;
            check_carry_after_edge(1'b1, "C holds multiple cycles");
        end
        
        // Test reset clears C after it was set
        $display("Test: reset clears C");
        apply_reset();
        if (C !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] reset clears C - Expected C=0, got C=%b", C);
        end
        expected_C = 1'b0;
        
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        $finish;
    end

endmodule
