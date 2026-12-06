module tb_REQ_ALU_BIT_MANIPULATION;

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

    // Clock generation
    always #5 Clk = ~Clk;

    // Task to apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI     <= 8'h00;
        KI     <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        @(negedge Clk);
    endtask

    // Task to run a single clock cycle with given inputs
    task automatic run_cycle(
        input logic [11:0] alu_op,
        input logic        we_psw,
        input logic [7:0]  di,
        input logic [7:0]  ki
    );
        CE     <= 1'b1;
        ALU_Op <= alu_op;
        WE_PSW <= we_psw;
        DI     <= di;
        KI     <= ki;
        @(posedge Clk);
        @(negedge Clk);
        CE     <= 1'b0;
    endtask

    // Function to compute expected mask from bit index
    function automatic logic [7:0] compute_mask(input logic [2:0] bit_idx);
        case (bit_idx)
            3'd0: compute_mask = 8'h01;
            3'd1: compute_mask = 8'h02;
            3'd2: compute_mask = 8'h04;
            3'd3: compute_mask = 8'h08;
            3'd4: compute_mask = 8'h10;
            3'd5: compute_mask = 8'h20;
            3'd6: compute_mask = 8'h40;
            3'd7: compute_mask = 8'h80;
            default: compute_mask = 8'h00;
        endcase
    endfunction

    // Function to compute expected U (bit set/clear result)
    function automatic logic [7:0] compute_U(
        input logic [7:0] di,
        input logic [2:0] bit_idx,
        input logic       set
    );
        logic [7:0] mask;
        mask = compute_mask(bit_idx);
        if (set)
            compute_U = di | mask;
        else
            compute_U = di & ~mask;
    endfunction

    // Function to compute expected T (masked bit)
    function automatic logic compute_T(
        input logic [7:0] di,
        input logic [2:0] bit_idx
    );
        logic [7:0] mask;
        mask = compute_mask(bit_idx);
        compute_T = |(di & mask);
    endfunction

    // Test procedure
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Apply reset
        apply_reset();

        // Test all bit masks and set/clear operations
        for (int bit_idx = 0; bit_idx < 8; bit_idx++) begin
            for (int set = 0; set < 2; set++) begin
                // Use a known DI pattern: alternating bits 0xA5 (10100101)
                // This gives both 0 and 1 bits to test set/clear
                logic [7:0] test_di;
                logic [7:0] expected_mask;
                logic [7:0] expected_U;
                logic       expected_T;
                logic [11:0] alu_op_val;

                test_di = 8'hA5;
                expected_mask = compute_mask(bit_idx[2:0]);
                expected_U    = compute_U(test_di, bit_idx[2:0], set[0]);
                expected_T    = compute_T(test_di, bit_idx[2:0]);

                // Construct ALU_Op:
                // ALU_Op[2:0] = Bit (bit index)
                // ALU_Op[3]   = Set (1=set, 0=clear)
                // Other bits set to select bit manipulation path.
                // Based on specification, the bit manipulation path is selected
                // when ALU_Op indicates bit operations. We need to set the
                // appropriate control bits to route U to the output and
                // enable the bit manipulation logic.
                //
                // From the specification:
                // - Bit (ALU_Op[2:0]) selects the bit
                // - Set (ALU_Op[3]) controls set vs clear
                // - The result U is stored and can be routed to DO
                //
                // We'll set ALU_Op to a value that enables bit manipulation.
                // The exact encoding is not fully specified, but we can infer
                // that the bit manipulation path is active when certain
                // higher bits are set. We'll use a pattern that exercises
                // the mask generation and U computation.
                //
                // For the purpose of this test, we set:
                // ALU_Op[2:0] = bit_idx
                // ALU_Op[3]   = set
                // ALU_Op[11:4] = 8'h00 (assuming this selects bit manipulation)
                alu_op_val = {8'h00, set[0], bit_idx[2:0]};

                // Run the operation
                run_cycle(alu_op_val, 1'b0, test_di, 8'h00);

                // Check the mask generation (internal signal Msk)
                // We can verify this indirectly through the output g (T)
                // and the DO output (which should reflect U if routed correctly)
                //
                // The specification says:
                // - Msk is generated based on Bit
                // - U stores result of bit set/reset on DI
                // - T is used for testing specific bits of DI
                // - g indicates result of bit test operation
                //
                // We need to check that g reflects T (the masked bit)
                // and that DO reflects U (the set/clear result)

                // Check g (should be T = masked bit of DI)
                if (g !== expected_T) begin
                    $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d %s: g mismatch. Expected %b, got %b",
                           bit_idx, set ? "set" : "clear", expected_T, g);
                end

                // Check DO (should be U = set/clear result)
                if (DO !== expected_U) begin
                    $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d %s: DO mismatch. Expected 0x%02h, got 0x%02h",
                           bit_idx, set ? "set" : "clear", expected_U, DO);
                end

                // Also test with a different DI pattern to ensure mask works correctly
                test_di = 8'h5A; // Inverse pattern
                expected_mask = compute_mask(bit_idx[2:0]);
                expected_U    = compute_U(test_di, bit_idx[2:0], set[0]);
                expected_T    = compute_T(test_di, bit_idx[2:0]);

                run_cycle(alu_op_val, 1'b0, test_di, 8'h00);

                if (g !== expected_T) begin
                    $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d %s (alt pattern): g mismatch. Expected %b, got %b",
                           bit_idx, set ? "set" : "clear", expected_T, g);
                end

                if (DO !== expected_U) begin
                    $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d %s (alt pattern): DO mismatch. Expected 0x%02h, got 0x%02h",
                           bit_idx, set ? "set" : "clear", expected_U, DO);
                end
            end
        end

        // Additional corner case: DI all zeros
        for (int bit_idx = 0; bit_idx < 8; bit_idx++) begin
            logic [7:0] test_di;
            logic [7:0] expected_U;
            logic       expected_T;
            logic [11:0] alu_op_val;

            test_di = 8'h00;
            // Test set operation on zero DI
            expected_U    = compute_U(test_di, bit_idx[2:0], 1'b1);
            expected_T    = compute_T(test_di, bit_idx[2:0]);
            alu_op_val = {8'h00, 1'b1, bit_idx[2:0]};

            run_cycle(alu_op_val, 1'b0, test_di, 8'h00);

            if (g !== expected_T) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Zero DI set bit %0d: g mismatch. Expected %b, got %b",
                       bit_idx, expected_T, g);
            end

            if (DO !== expected_U) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Zero DI set bit %0d: DO mismatch. Expected 0x%02h, got 0x%02h",
                       bit_idx, expected_U, DO);
            end

            // Test clear operation on zero DI
            expected_U    = compute_U(test_di, bit_idx[2:0], 1'b0);
            expected_T    = compute_T(test_di, bit_idx[2:0]);
            alu_op_val = {8'h00, 1'b0, bit_idx[2:0]};

            run_cycle(alu_op_val, 1'b0, test_di, 8'h00);

            if (g !== expected_T) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Zero DI clear bit %0d: g mismatch. Expected %b, got %b",
                       bit_idx, expected_T, g);
            end

            if (DO !== expected_U) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Zero DI clear bit %0d: DO mismatch. Expected 0x%02h, got 0x%02h",
                       bit_idx, expected_U, DO);
            end
        end

        // Additional corner case: DI all ones
        for (int bit_idx = 0; bit_idx < 8; bit_idx++) begin
            logic [7:0] test_di;
            logic [7:0] expected_U;
            logic       expected_T;
            logic [11:0] alu_op_val;

            test_di = 8'hFF;
            // Test set operation on all-ones DI
            expected_U    = compute_U(test_di, bit_idx[2:0], 1'b1);
            expected_T    = compute_T(test_di, bit_idx[2:0]);
            alu_op_val = {8'h00, 1'b1, bit_idx[2:0]};

            run_cycle(alu_op_val, 1'b0, test_di, 8'h00);

            if (g !== expected_T) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] All-ones DI set bit %0d: g mismatch. Expected %b, got %b",
                       bit_idx, expected_T, g);
            end

            if (DO !== expected_U) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] All-ones DI set bit %0d: DO mismatch. Expected 0x%02h, got 0x%02h",
                       bit_idx, expected_U, DO);
            end

            // Test clear operation on all-ones DI
            expected_U    = compute_U(test_di, bit_idx[2:0], 1'b0);
            expected_T    = compute_T(test_di, bit_idx[2:0]);
            alu_op_val = {8'h00, 1'b0, bit_idx[2:0]};

            run_cycle(alu_op_val, 1'b0, test_di, 8'h00);

            if (g !== expected_T) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] All-ones DI clear bit %0d: g mismatch. Expected %b, got %b",
                       bit_idx, expected_T, g);
            end

            if (DO !== expected_U) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] All-ones DI clear bit %0d: DO mismatch. Expected 0x%02h, got 0x%02h",
                       bit_idx, expected_U, DO);
            end
        end

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
