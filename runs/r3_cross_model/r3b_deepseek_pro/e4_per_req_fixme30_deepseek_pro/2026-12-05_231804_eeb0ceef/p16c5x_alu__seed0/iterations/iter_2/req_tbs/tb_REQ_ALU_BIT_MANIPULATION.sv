module tb_REQ_ALU_BIT_MANIPULATION;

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
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI     <= 8'h00;
        KI     <= 8'h00;
        repeat(3) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to wait for a clock cycle with CE high
    task automatic wait_cycle();
        CE <= 1'b1;
        @(posedge Clk);
        CE <= 1'b0;
    endtask

    // Function to compute expected U (set or clear bit)
    function automatic [7:0] compute_U(input [2:0] bit_val, input set_val, input [7:0] di_val);
        reg [7:0] mask;
        mask = 8'b1 << bit_val;
        if (set_val)
            compute_U = di_val | mask;
        else
            compute_U = di_val & ~mask;
    endfunction

    // Function to compute expected T (masked bit value)
    function automatic compute_T(input [2:0] bit_val, input [7:0] di_val);
        compute_T = (di_val >> bit_val) & 1'b1;
    endfunction

    // Task to configure and run a bit manipulation operation
    // ALU_Op encoding for bit operations:
    //   ALU_Op[11:4] = 8'h20 selects bit manipulation path
    //   ALU_Op[3]    = Set (1=set, 0=clear)
    //   ALU_Op[2:0]  = Bit index
    // The result U is routed to W when WE_W is active.
    // We verify U through W by enabling WE_W via ALU_Op encoding.
    // Based on specification: WE_W is derived from ALU_Op.
    // For bit manipulation, ALU_Op[11:4]=8'h20 with ALU_Op[7]=1 enables W write.
    task automatic check_bit_op(
        input [2:0] bit_val,
        input       set_val,
        input [7:0] di_val,
        input [7:0] exp_U,
        input       exp_T
    );
        reg [11:0] alu_op_local;
        // Construct ALU_Op: upper 8 bits = 8'hA0 to enable WE_W (bit 7 set)
        // This routes U to W register for verification
        alu_op_local = {4'hA, 1'b0, set_val, bit_val};
        ALU_Op <= alu_op_local;
        DI     <= di_val;
        WE_PSW <= 1'b0;
        wait_cycle();

        // Check g output (T signal - masked bit value)
        if (g !== exp_T) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d, Set=%0d, DI=0x%02h: Expected g=%0b, got %0b",
                   bit_val, set_val, di_val, exp_T, g);
        end

        // Check W register (U result routed to W)
        if (W !== exp_U) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d, Set=%0d, DI=0x%02h: Expected W=0x%02h, got 0x%02h",
                   bit_val, set_val, di_val, exp_U, W);
        end
    endtask

    // Test procedure
    initial begin
        // Declare all local variables at the top of the block
        integer bit_idx;
        logic [2:0] b;
        logic [7:0] di_val;
        logic [7:0] exp_U_set;
        logic [7:0] exp_U_clear;
        logic       exp_T;

        // Initialize
        Clk = 0;
        Rst = 1;
        CE  = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI     = 8'h00;
        KI     = 8'h00;

        // Apply reset
        apply_reset();

        // Test with DI = 0x55 (0101_0101)
        $display("Testing bit manipulation with DI=0x55");
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            b = bit_idx[2:0];
            di_val = 8'h55;
            exp_T = compute_T(b, di_val);
            exp_U_set = compute_U(b, 1'b1, di_val);
            exp_U_clear = compute_U(b, 1'b0, di_val);

            check_bit_op(b, 1'b1, di_val, exp_U_set, exp_T);
            check_bit_op(b, 1'b0, di_val, exp_U_clear, exp_T);
        end

        // Test with DI = 0xAA (1010_1010)
        $display("Testing bit manipulation with DI=0xAA");
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            b = bit_idx[2:0];
            di_val = 8'hAA;
            exp_T = compute_T(b, di_val);
            exp_U_set = compute_U(b, 1'b1, di_val);
            exp_U_clear = compute_U(b, 1'b0, di_val);

            check_bit_op(b, 1'b1, di_val, exp_U_set, exp_T);
            check_bit_op(b, 1'b0, di_val, exp_U_clear, exp_T);
        end

        // Test with DI = 0x00 (all zeros)
        $display("Testing bit manipulation with DI=0x00");
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            b = bit_idx[2:0];
            di_val = 8'h00;
            exp_T = compute_T(b, di_val);
            exp_U_set = compute_U(b, 1'b1, di_val);
            exp_U_clear = compute_U(b, 1'b0, di_val);

            check_bit_op(b, 1'b1, di_val, exp_U_set, exp_T);
            check_bit_op(b, 1'b0, di_val, exp_U_clear, exp_T);
        end

        // Test with DI = 0xFF (all ones)
        $display("Testing bit manipulation with DI=0xFF");
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            b = bit_idx[2:0];
            di_val = 8'hFF;
            exp_T = compute_T(b, di_val);
            exp_U_set = compute_U(b, 1'b1, di_val);
            exp_U_clear = compute_U(b, 1'b0, di_val);

            check_bit_op(b, 1'b1, di_val, exp_U_set, exp_T);
            check_bit_op(b, 1'b0, di_val, exp_U_clear, exp_T);
        end

        // Test with isolated bits (only target bit set)
        $display("Testing bit manipulation with isolated bits");
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            b = bit_idx[2:0];
            di_val = 8'b1 << b;
            exp_T = compute_T(b, di_val);
            exp_U_set = compute_U(b, 1'b1, di_val);
            exp_U_clear = compute_U(b, 1'b0, di_val);

            check_bit_op(b, 1'b1, di_val, exp_U_set, exp_T);
            check_bit_op(b, 1'b0, di_val, exp_U_clear, exp_T);
        end

        // Test with target bit clear, all others set
        $display("Testing bit manipulation with target bit clear, others set");
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            b = bit_idx[2:0];
            di_val = ~(8'b1 << b);
            exp_T = compute_T(b, di_val);
            exp_U_set = compute_U(b, 1'b1, di_val);
            exp_U_clear = compute_U(b, 1'b0, di_val);

            check_bit_op(b, 1'b1, di_val, exp_U_set, exp_T);
            check_bit_op(b, 1'b0, di_val, exp_U_clear, exp_T);
        end

        $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
        $finish;
    end

endmodule
