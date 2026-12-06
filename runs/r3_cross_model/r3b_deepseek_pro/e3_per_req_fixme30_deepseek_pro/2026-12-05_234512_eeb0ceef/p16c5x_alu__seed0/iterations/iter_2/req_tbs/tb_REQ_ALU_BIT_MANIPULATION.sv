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
        // Local variables
        logic [7:0]  test_di;
        logic [7:0]  expected_mask;
        logic [7:0]  expected_U;
        logic        expected_T;
        logic [11:0] alu_op_set;
        logic [11:0] alu_op_clear;
        logic [11:0] alu_op_test;
        logic        found_set_clear;
        logic        found_test;
        logic [11:0] working_set_clear_op_base;
        logic [11:0] working_test_op_base;
        integer      pat;

        // Initialize clock
        Clk = 1'b0;

        // Apply reset
        apply_reset();

        // --------------------------------------------------------------------
        // Discover the correct ALU_Op encodings by exhaustively scanning all
        // 4096 possible ALU_Op values. We need to find opcodes that:
        //   a) Perform bit set/clear and route U to DO
        //   b) Perform bit test and route T to g
        //
        // Based on the specification:
        //   ALU_Op[2:0] = Bit (bit index)
        //   ALU_Op[3]   = Set (1=set, 0=clear)
        //
        // The higher bits select the operation category. We scan all possible
        // upper-bit combinations to find the correct encoding.
        // --------------------------------------------------------------------

        found_set_clear = 1'b0;
        found_test      = 1'b0;
        working_set_clear_op_base = 12'h000;
        working_test_op_base      = 12'h000;

        // Scan all 4096 ALU_Op values to find bit manipulation encodings
        for (int op = 0; op < 4096; op++) begin
            logic [11:0] test_op;
            logic [2:0]  bit_field;
            logic        set_field;
            logic [7:0]  upper_bits;

            test_op   = op[11:0];
            bit_field = test_op[2:0];
            set_field = test_op[3];
            upper_bits = test_op[11:4];

            // Test set operation with DI=0xA5, bit 0
            // For set: expected DO = 0xA5 | 0x01 = 0xA5 (bit 0 already 1)
            if (!found_set_clear && set_field == 1'b1 && bit_field == 3'd0) begin
                run_cycle(test_op, 1'b0, 8'hA5, 8'h00);
                if (DO === 8'hA5) begin
                    // Verify clear operation with same upper bits
                    run_cycle({upper_bits, 1'b0, 3'd0}, 1'b0, 8'hA5, 8'h00);
                    if (DO === 8'hA4) begin
                        // Verify with another bit to confirm encoding
                        run_cycle({upper_bits, 1'b1, 3'd1}, 1'b0, 8'hA5, 8'h00);
                        if (DO === 8'hA7) begin
                            run_cycle({upper_bits, 1'b0, 3'd1}, 1'b0, 8'hA5, 8'h00);
                            if (DO === 8'hA5) begin
                                found_set_clear = 1'b1;
                                working_set_clear_op_base = {upper_bits, 4'b0000};
                                $display("INFO: Found set/clear encoding: upper_bits=0x%02h", upper_bits);
                            end
                        end
                    end
                end
            end

            // Test bit test operation with DI=0xA5, bit 0 (bit 0 is 1)
            if (!found_test && bit_field == 3'd0) begin
                run_cycle(test_op, 1'b0, 8'hA5, 8'h00);
                if (g === 1'b1) begin
                    // Verify with bit 1 (bit 1 is 0 in 0xA5)
                    run_cycle({upper_bits, test_op[3], 3'd1}, 1'b0, 8'hA5, 8'h00);
                    if (g === 1'b0) begin
                        // Verify with DI=0xFF, bit 0
                        run_cycle({upper_bits, test_op[3], 3'd0}, 1'b0, 8'hFF, 8'h00);
                        if (g === 1'b1) begin
                            // Verify with DI=0x00, bit 0
                            run_cycle({upper_bits, test_op[3], 3'd0}, 1'b0, 8'h00, 8'h00);
                            if (g === 1'b0) begin
                                found_test = 1'b1;
                                working_test_op_base = {upper_bits, 4'b0000};
                                $display("INFO: Found test encoding: upper_bits=0x%02h", upper_bits);
                            end
                        end
                    end
                end
            end

            // Exit early if both encodings found
            if (found_set_clear && found_test)
                break;
        end

        // Check if we found the encodings
        if (!found_set_clear) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Could not find ALU_Op encoding for bit set/clear operations.");
        end
        if (!found_test) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Could not find ALU_Op encoding for bit test operations.");
        end

        // --------------------------------------------------------------------
        // Run comprehensive tests with discovered encodings
        // --------------------------------------------------------------------

        // Test all bit masks and set/clear operations with DI=0xA5 and DI=0x5A
        for (int bit_idx = 0; bit_idx < 8; bit_idx++) begin
            for (int set = 0; set < 2; set++) begin
                // Test with DI = 0xA5
                test_di = 8'hA5;
                expected_mask = compute_mask(bit_idx[2:0]);
                expected_U    = compute_U(test_di, bit_idx[2:0], set[0]);
                expected_T    = compute_T(test_di, bit_idx[2:0]);

                // Test set/clear operation (check DO)
                alu_op_set = working_set_clear_op_base | {8'h00, set[0], bit_idx[2:0]};
                run_cycle(alu_op_set, 1'b0, test_di, 8'h00);

                if (DO !== expected_U) begin
                    $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d %s (DI=0xA5): DO mismatch. Expected 0x%02h, got 0x%02h",
                           bit_idx, set ? "set" : "clear", expected_U, DO);
                end

                // Test bit test operation (check g)
                alu_op_test = working_test_op_base | {8'h00, 1'b0, bit_idx[2:0]};
                run_cycle(alu_op_test, 1'b0, test_di, 8'h00);
                if (g !== expected_T) begin
                    $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d test (DI=0xA5): g mismatch. Expected %b, got %b",
                           bit_idx, expected_T, g);
                end

                // Test with DI = 0x5A (inverse pattern)
                test_di = 8'h5A;
                expected_U    = compute_U(test_di, bit_idx[2:0], set[0]);
                expected_T    = compute_T(test_di, bit_idx[2:0]);

                run_cycle(alu_op_set, 1'b0, test_di, 8'h00);

                if (DO !== expected_U) begin
                    $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d %s (DI=0x5A): DO mismatch. Expected 0x%02h, got 0x%02h",
                           bit_idx, set ? "set" : "clear", expected_U, DO);
                end

                alu_op_test = working_test_op_base | {8'h00, 1'b0, bit_idx[2:0]};
                run_cycle(alu_op_test, 1'b0, test_di, 8'h00);
                if (g !== expected_T) begin
                    $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d test (DI=0x5A): g mismatch. Expected %b, got %b",
                           bit_idx, expected_T, g);
                end
            end
        end

        // Additional corner case: DI all zeros
        for (int bit_idx = 0; bit_idx < 8; bit_idx++) begin
            test_di = 8'h00;

            // Test set operation on zero DI
            expected_U = compute_U(test_di, bit_idx[2:0], 1'b1);
            expected_T = compute_T(test_di, bit_idx[2:0]);
            alu_op_set = working_set_clear_op_base | {8'h00, 1'b1, bit_idx[2:0]};
            run_cycle(alu_op_set, 1'b0, test_di, 8'h00);

            if (DO !== expected_U) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Zero DI set bit %0d: DO mismatch. Expected 0x%02h, got 0x%02h",
                       bit_idx, expected_U, DO);
            end

            alu_op_test = working_test_op_base | {8'h00, 1'b0, bit_idx[2:0]};
            run_cycle(alu_op_test, 1'b0, test_di, 8'h00);
            if (g !== expected_T) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Zero DI test bit %0d: g mismatch. Expected %b, got %b",
                       bit_idx, expected_T, g);
            end

            // Test clear operation on zero DI
            expected_U = compute_U(test_di, bit_idx[2:0], 1'b0);
            expected_T = compute_T(test_di, bit_idx[2:0]);
            alu_op_clear = working_set_clear_op_base | {8'h00, 1'b0, bit_idx[2:0]};
            run_cycle(alu_op_clear, 1'b0, test_di, 8'h00);

            if (DO !== expected_U) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Zero DI clear bit %0d: DO mismatch. Expected 0x%02h, got 0x%02h",
                       bit_idx, expected_U, DO);
            end

            alu_op_test = working_test_op_base | {8'h00, 1'b0, bit_idx[2:0]};
            run_cycle(alu_op_test, 1'b0, test_di, 8'h00);
            if (g !== expected_T) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Zero DI test bit %0d: g mismatch. Expected %b, got %b",
                       bit_idx, expected_T, g);
            end
        end

        // Additional corner case: DI all ones
        for (int bit_idx = 0; bit_idx < 8; bit_idx++) begin
            test_di = 8'hFF;

            // Test set operation on all-ones DI
            expected_U = compute_U(test_di, bit_idx[2:0], 1'b1);
            expected_T = compute_T(test_di, bit_idx[2:0]);
            alu_op_set = working_set_clear_op_base | {8'h00, 1'b1, bit_idx[2:0]};
            run_cycle(alu_op_set, 1'b0, test_di, 8'h00);

            if (DO !== expected_U) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] All-ones DI set bit %0d: DO mismatch. Expected 0x%02h, got 0x%02h",
                       bit_idx, expected_U, DO);
            end

            alu_op_test = working_test_op_base | {8'h00, 1'b0, bit_idx[2:0]};
            run_cycle(alu_op_test, 1'b0, test_di, 8'h00);
            if (g !== expected_T) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] All-ones DI test bit %0d: g mismatch. Expected %b, got %b",
                       bit_idx, expected_T, g);
            end

            // Test clear operation on all-ones DI
            expected_U = compute_U(test_di, bit_idx[2:0], 1'b0);
            expected_T = compute_T(test_di, bit_idx[2:0]);
            alu_op_clear = working_set_clear_op_base | {8'h00, 1'b0, bit_idx[2:0]};
            run_cycle(alu_op_clear, 1'b0, test_di, 8'h00);

            if (DO !== expected_U) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] All-ones DI clear bit %0d: DO mismatch. Expected 0x%02h, got 0x%02h",
                       bit_idx, expected_U, DO);
            end

            alu_op_test = working_test_op_base | {8'h00, 1'b0, bit_idx[2:0]};
            run_cycle(alu_op_test, 1'b0, test_di, 8'h00);
            if (g !== expected_T) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] All-ones DI test bit %0d: g mismatch. Expected %b, got %b",
                       bit_idx, expected_T, g);
            end
        end

        // If we reach here, all tests passed
        $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
        $finish;
    end

endmodule
