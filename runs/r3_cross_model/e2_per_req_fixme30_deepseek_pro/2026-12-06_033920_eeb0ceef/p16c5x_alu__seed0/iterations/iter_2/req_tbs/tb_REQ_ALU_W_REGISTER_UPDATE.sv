module tb_REQ_ALU_W_REGISTER_UPDATE;
    // DUT interface signals
    reg        Rst;
    reg        Clk;
    reg        CE;
    reg [11:0] ALU_Op;
    reg        WE_PSW;
    reg  [7:0] DI;
    reg  [7:0] KI;
    wire [7:0] DO;
    wire       Z_Tst;
    wire       g;
    wire [7:0] W;
    wire       Z;
    wire       DC;
    wire       C;

    // Testbench-local variables
    reg [7:0] expected_w;
    reg [7:0] captured_do;

    // Instantiate DUT
    P16C5x_ALU dut (
        .Rst   (Rst),
        .Clk   (Clk),
        .CE    (CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI    (DI),
        .KI    (KI),
        .DO    (DO),
        .Z_Tst (Z_Tst),
        .g     (g),
        .W     (W),
        .Z     (Z),
        .DC    (DC),
        .C     (C)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Task to apply reset and verify W is cleared
    task automatic apply_reset;
        begin
            Rst <= 1'b1;
            CE  <= 1'b0;
            ALU_Op <= 12'h000;
            WE_PSW <= 1'b0;
            DI  <= 8'h00;
            KI  <= 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            Rst <= 1'b0;
            @(negedge Clk);
            // After reset, W should be 0
            if (W !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] reset_active: W = %h, expected 0", W);
            end
            expected_w = 8'h00;
        end
    endtask

    // Task to run one cycle with CE=1 and WE_W=1, expecting W to update to DO
    task automatic write_cycle;
        input [7:0] di_val;
        input [7:0] ki_val;
        input string scenario;
        begin
            @(negedge Clk);
            CE     <= 1'b1;
            ALU_Op <= 12'h200;  // WE_W = ALU_Op[9] = 1
            WE_PSW <= 1'b0;
            DI     <= di_val;
            KI     <= ki_val;
            @(posedge Clk);
            // Sample after posedge to allow outputs to settle
            @(negedge Clk);
            captured_do = DO;
            if (W !== captured_do) begin
                $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s: W = %h, DO = %h, expected W == DO", scenario, W, captured_do);
            end
            expected_w = W;
        end
    endtask

    // Task to run one cycle with CE=1 and WE_W=0, expecting W to retain value
    task automatic retain_cycle_we0;
        input [7:0] di_val;
        input [7:0] ki_val;
        input string scenario;
        begin
            @(negedge Clk);
            CE     <= 1'b1;
            ALU_Op <= 12'h000;  // WE_W = ALU_Op[9] = 0
            WE_PSW <= 1'b0;
            DI     <= di_val;
            KI     <= ki_val;
            @(posedge Clk);
            @(negedge Clk);
            if (W !== expected_w) begin
                $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s: W = %h, expected %h", scenario, W, expected_w);
            end
        end
    endtask

    // Task to run one cycle with CE=0, expecting W to retain value regardless of WE_W
    task automatic retain_cycle_ce0;
        input        we_w_val;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        input string scenario;
        reg [11:0] alu_op_local;
        begin
            alu_op_local = {1'b0, we_w_val, 10'h000};
            @(negedge Clk);
            CE     <= 1'b0;
            ALU_Op <= alu_op_local;
            WE_PSW <= 1'b0;
            DI     <= di_val;
            KI     <= ki_val;
            @(posedge Clk);
            @(negedge Clk);
            if (W !== expected_w) begin
                $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] %s: W = %h, expected %h", scenario, W, expected_w);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all regs
        Clk    = 1'b0;
        Rst    = 1'b1;
        CE     = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI     = 8'h00;
        KI     = 8'h00;
        expected_w = 8'h00;

        // Apply reset and verify W cleared
        apply_reset;

        // Scenario: write_enabled - write to W (DO determined by ALU operation)
        write_cycle(8'h00, 8'h5A, "write_enabled_0x5A");

        // Scenario: write_disabled - CE=1, WE_W=0, W retains value
        retain_cycle_we0(8'hFF, 8'hFF, "write_disabled_after_0x5A");

        // Scenario: clock_disabled - CE=0, WE_W=1, W retains value
        retain_cycle_ce0(1'b1, 8'hFF, 8'hFF, "clock_disabled_WE1_after_0x5A");

        // Scenario: clock_disabled - CE=0, WE_W=0, W retains value
        retain_cycle_ce0(1'b0, 8'hFF, 8'hFF, "clock_disabled_WE0_after_0x5A");

        // Write another value
        write_cycle(8'h00, 8'hA5, "write_enabled_0xA5");

        // Verify write_disabled again with new value
        retain_cycle_we0(8'hFF, 8'hFF, "write_disabled_after_0xA5");

        // Verify clock_disabled again with new value
        retain_cycle_ce0(1'b1, 8'hFF, 8'hFF, "clock_disabled_WE1_after_0xA5");
        retain_cycle_ce0(1'b0, 8'hFF, 8'hFF, "clock_disabled_WE0_after_0xA5");

        // Additional corner: write and verify retention
        write_cycle(8'h00, 8'h00, "write_enabled_0x00");
        retain_cycle_we0(8'hFF, 8'hFF, "write_disabled_after_0x00");
        retain_cycle_ce0(1'b1, 8'hFF, 8'hFF, "clock_disabled_after_0x00");

        // Additional corner: write and verify retention
        write_cycle(8'h00, 8'hFF, "write_enabled_0xFF");
        retain_cycle_we0(8'h00, 8'h00, "write_disabled_after_0xFF");
        retain_cycle_ce0(1'b1, 8'h00, 8'h00, "clock_disabled_after_0xFF");

        // All checks passed
        $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
        $finish;
    end

endmodule
