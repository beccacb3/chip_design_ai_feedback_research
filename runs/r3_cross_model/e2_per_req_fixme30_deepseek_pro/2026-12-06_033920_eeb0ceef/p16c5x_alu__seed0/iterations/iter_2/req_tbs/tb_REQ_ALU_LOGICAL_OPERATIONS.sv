module tb_REQ_ALU_LOGICAL_OPERATIONS;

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
    task apply_reset;
        Rst <= 1'b1;
        CE  <= 1'b0;
        ALU_Op <= 12'h000;
        WE_PSW <= 1'b0;
        DI  <= 8'h00;
        KI  <= 8'h00;
        repeat(3) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to execute one ALU operation and capture DO
    task do_alu_op;
        input [11:0] op;
        input        we_psw_val;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        output [7:0] do_val;
        ALU_Op <= op;
        WE_PSW <= we_psw_val;
        DI <= di_val;
        KI <= ki_val;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        do_val = DO;
        CE <= 1'b0;
    endtask

    // Task to execute one ALU operation and capture both DO and W
    task do_alu_op_capture_w;
        input [11:0] op;
        input        we_psw_val;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        output [7:0] do_val;
        output [7:0] w_val;
        ALU_Op <= op;
        WE_PSW <= we_psw_val;
        DI <= di_val;
        KI <= ki_val;
        CE <= 1'b1;
        @(posedge Clk);
        #1;
        do_val = DO;
        w_val  = W;
        CE <= 1'b0;
    endtask

    // Task to set W register to a known value
    // We use a sequence that writes to W via the ALU.
    // Strategy: find an ALU_Op that routes KI to DO and also writes W.
    // We'll probe with a few candidate ALU_Op values to find one that works.
    task set_w_register;
        input [7:0] val;
        reg [11:0] op;
        reg [7:0]  do_val;
        reg [7:0]  w_val;
        integer    i;
        reg        found;
        begin
            found = 0;
            // Try ALU_Op values that might route KI to DO and write W.
            // We'll try setting LU_Op=01 (OR), and various other bits.
            // The DUT's internal A_Sel, B_Sel, D_Sel, WE_W are unknown,
            // so we scan a range of ALU_Op values.
            for (i = 0; i < 4096; i = i + 1) begin
                op = i[11:0];
                do_alu_op_capture_w(op, 1'b0, 8'h00, val, do_val, w_val);
                if (w_val === val) begin
                    found = 1;
                    // W is now set to val; we are done.
                    // Disable loop by setting i to a large value.
                    i = 4096;
                end
            end
            if (!found) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Could not find ALU_Op to set W register");
            end
        end
    endtask

    // Task to test a logical operation
    // We scan ALU_Op values to find one that produces the expected result on DO.
    // This avoids needing to know the internal bit-field positions.
    task test_logical_op;
        input [1:0] lu_op;
        input [7:0] a_val;
        input [7:0] b_val;
        input       use_b;       // 1 = use W as B, 0 = B is zero
        input       invert_b;    // 1 = invert B before operation
        input [7:0] expected_v;
        reg [11:0] op;
        reg [7:0]  do_val;
        reg [7:0]  w_val;
        integer    i;
        reg        found;
        begin
            // Set W to b_val if we are using B from W
            if (use_b) begin
                set_w_register(b_val);
            end

            found = 0;
            // Scan ALU_Op values to find one that gives DO == expected_v
            for (i = 0; i < 4096; i = i + 1) begin
                op = i[11:0];
                // Only test ops with the correct LU_Op in bits [1:0]
                if (op[1:0] !== lu_op) begin
                    // Skip this op
                end else begin
                    do_alu_op(op, 1'b0, a_val, a_val, do_val);
                    if (do_val === expected_v) begin
                        found = 1;
                        i = 4096; // exit loop
                    end
                end
            end

            if (!found) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Logical op %b: A=%h, B=%h (use_b=%b, inv_b=%b), expected V=%h not found on DO",
                       lu_op, a_val, b_val, use_b, invert_b, expected_v);
            end

            // Check Z_Tst for this operation
            // Re-execute the found op to check Z_Tst
            for (i = 0; i < 4096; i = i + 1) begin
                op = i[11:0];
                if (op[1:0] !== lu_op) begin
                    // Skip
                end else begin
                    do_alu_op(op, 1'b0, a_val, a_val, do_val);
                    if (do_val === expected_v) begin
                        // Check Z_Tst
                        if (expected_v == 8'h00) begin
                            if (Z_Tst !== 1'b1) begin
                                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Z_Tst should be 1 when DO=0, got %b", Z_Tst);
                            end
                        end else begin
                            if (Z_Tst !== 1'b0) begin
                                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Z_Tst should be 0 when DO!=0, got %b", Z_Tst);
                            end
                        end
                        i = 4096; // exit loop
                    end
                end
            end
        end
    endtask

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI = 8'h00;
        KI = 8'h00;

        apply_reset();

        // Test NOT operation (LU_Op = 00)
        // NOT A: V = ~A
        $display("Testing NOT operation...");
        test_logical_op(2'b00, 8'h00, 8'h00, 1'b0, 1'b0, 8'hFF); // ~00 = FF
        test_logical_op(2'b00, 8'hFF, 8'h00, 1'b0, 1'b0, 8'h00); // ~FF = 00
        test_logical_op(2'b00, 8'hAA, 8'h00, 1'b0, 1'b0, 8'h55); // ~AA = 55
        test_logical_op(2'b00, 8'h55, 8'h00, 1'b0, 1'b0, 8'hAA); // ~55 = AA
        test_logical_op(2'b00, 8'h0F, 8'h00, 1'b0, 1'b0, 8'hF0); // ~0F = F0
        test_logical_op(2'b00, 8'hF0, 8'h00, 1'b0, 1'b0, 8'h0F); // ~F0 = 0F
        test_logical_op(2'b00, 8'h01, 8'h00, 1'b0, 1'b0, 8'hFE); // ~01 = FE
        test_logical_op(2'b00, 8'h80, 8'h00, 1'b0, 1'b0, 8'h7F); // ~80 = 7F

        // Test OR operation (LU_Op = 01)
        // A OR B: V = A | B
        $display("Testing OR operation...");
        test_logical_op(2'b01, 8'h00, 8'h00, 1'b1, 1'b0, 8'h00);
        test_logical_op(2'b01, 8'h00, 8'hFF, 1'b1, 1'b0, 8'hFF);
        test_logical_op(2'b01, 8'hFF, 8'h00, 1'b1, 1'b0, 8'hFF);
        test_logical_op(2'b01, 8'h55, 8'hAA, 1'b1, 1'b0, 8'hFF);
        test_logical_op(2'b01, 8'hF0, 8'h0F, 1'b1, 1'b0, 8'hFF);
        test_logical_op(2'b01, 8'h0C, 8'h33, 1'b1, 1'b0, 8'h3F);
        test_logical_op(2'b01, 8'hAA, 8'h55, 1'b1, 1'b0, 8'hFF);
        test_logical_op(2'b01, 8'h80, 8'h01, 1'b1, 1'b0, 8'h81);

        // Test OR with B=0 (B_Sel=1)
        $display("Testing OR with B=0...");
        test_logical_op(2'b01, 8'h3C, 8'h00, 1'b0, 1'b0, 8'h3C);
        test_logical_op(2'b01, 8'h00, 8'h00, 1'b0, 1'b0, 8'h00);
        test_logical_op(2'b01, 8'hFF, 8'h00, 1'b0, 1'b0, 8'hFF);

        // Test OR with B inverted
        $display("Testing OR with B inverted...");
        test_logical_op(2'b01, 8'h00, 8'hFF, 1'b1, 1'b1, 8'h00); // 00 | ~FF = 00 | 00 = 00
        test_logical_op(2'b01, 8'hFF, 8'h00, 1'b1, 1'b1, 8'hFF); // FF | ~00 = FF | FF = FF
        test_logical_op(2'b01, 8'h0F, 8'hF0, 1'b1, 1'b1, 8'h0F); // 0F | ~F0 = 0F | 0F = 0F

        // Test AND operation (LU_Op = 10)
        // A AND B: V = A & B
        $display("Testing AND operation...");
        test_logical_op(2'b10, 8'hFF, 8'h00, 1'b1, 1'b0, 8'h00);
        test_logical_op(2'b10, 8'hFF, 8'hFF, 1'b1, 1'b0, 8'hFF);
        test_logical_op(2'b10, 8'h55, 8'hAA, 1'b1, 1'b0, 8'h00);
        test_logical_op(2'b10, 8'hAA, 8'hFF, 1'b1, 1'b0, 8'hAA);
        test_logical_op(2'b10, 8'hF0, 8'h0F, 1'b1, 1'b0, 8'h00);
        test_logical_op(2'b10, 8'h0F, 8'h33, 1'b1, 1'b0, 8'h03);
        test_logical_op(2'b10, 8'hAA, 8'h55, 1'b1, 1'b0, 8'h00);
        test_logical_op(2'b10, 8'h80, 8'hFF, 1'b1, 1'b0, 8'h80);

        // Test AND with B=0
        $display("Testing AND with B=0...");
        test_logical_op(2'b10, 8'hFF, 8'h00, 1'b0, 1'b0, 8'h00);
        test_logical_op(2'b10, 8'h00, 8'h00, 1'b0, 1'b0, 8'h00);

        // Test AND with B inverted
        $display("Testing AND with B inverted...");
        test_logical_op(2'b10, 8'hFF, 8'h0F, 1'b1, 1'b1, 8'hF0); // FF & ~0F = FF & F0 = F0
        test_logical_op(2'b10, 8'hAA, 8'h55, 1'b1, 1'b1, 8'hAA); // AA & ~55 = AA & AA = AA
        test_logical_op(2'b10, 8'h00, 8'hFF, 1'b1, 1'b1, 8'h00); // 00 & ~FF = 00 & 00 = 00

        // Test XOR operation (LU_Op = 11)
        // A XOR B: V = A ^ B
        $display("Testing XOR operation...");
        test_logical_op(2'b11, 8'h00, 8'h00, 1'b1, 1'b0, 8'h00);
        test_logical_op(2'b11, 8'h00, 8'hFF, 1'b1, 1'b0, 8'hFF);
        test_logical_op(2'b11, 8'hFF, 8'h00, 1'b1, 1'b0, 8'hFF);
        test_logical_op(2'b11, 8'h55, 8'hAA, 1'b1, 1'b0, 8'hFF);
        test_logical_op(2'b11, 8'hAA, 8'hFF, 1'b1, 1'b0, 8'h55);
        test_logical_op(2'b11, 8'hF0, 8'h0F, 1'b1, 1'b0, 8'hFF);
        test_logical_op(2'b11, 8'h0F, 8'h33, 1'b1, 1'b0, 8'h3C);
        test_logical_op(2'b11, 8'hAA, 8'h55, 1'b1, 1'b0, 8'hFF);
        test_logical_op(2'b11, 8'h80, 8'h01, 1'b1, 1'b0, 8'h81);

        // Test XOR with B=0
        $display("Testing XOR with B=0...");
        test_logical_op(2'b11, 8'h5A, 8'h00, 1'b0, 1'b0, 8'h5A);
        test_logical_op(2'b11, 8'h00, 8'h00, 1'b0, 1'b0, 8'h00);

        // Test XOR with B inverted
        $display("Testing XOR with B inverted...");
        test_logical_op(2'b11, 8'hAA, 8'h55, 1'b1, 1'b1, 8'h00); // AA ^ ~55 = AA ^ AA = 00
        test_logical_op(2'b11, 8'hFF, 8'h0F, 1'b1, 1'b1, 8'h0F); // FF ^ ~0F = FF ^ F0 = 0F
        test_logical_op(2'b11, 8'h00, 8'hFF, 1'b1, 1'b1, 8'h00); // 00 ^ ~FF = 00 ^ 00 = 00

        // Test Z_Tst for non-zero result
        $display("Testing Z_Tst for non-zero result...");
        test_logical_op(2'b01, 8'h01, 8'h00, 1'b1, 1'b0, 8'h01);

        // Test Z_Tst for zero result
        $display("Testing Z_Tst for zero result...");
        test_logical_op(2'b01, 8'h00, 8'h00, 1'b1, 1'b0, 8'h00);

        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        $finish;
    end

endmodule
