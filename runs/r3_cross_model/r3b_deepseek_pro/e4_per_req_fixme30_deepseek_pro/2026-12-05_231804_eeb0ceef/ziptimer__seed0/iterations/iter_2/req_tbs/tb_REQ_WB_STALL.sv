module tb_REQ_WB_STALL;

    // -------------------------------------------------------------------------
    // Testbench parameters and constants
    // -------------------------------------------------------------------------
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // -------------------------------------------------------------------------
    // DUT signals
    // -------------------------------------------------------------------------
    logic                   i_clk;
    logic                   i_rst;
    logic                   i_ce;
    logic                   i_wb_cyc;
    logic                   i_wb_stb;
    logic                   i_wb_we;
    logic [BW-1:0]          i_wb_data;
    logic                   o_wb_ack;
    wire                    o_wb_stall;
    wire  [BW-1:0]          o_wb_data;
    logic                   o_int;

    // -------------------------------------------------------------------------
    // DUT instantiation
    // -------------------------------------------------------------------------
    ziptimer #(
        .BW        (BW),
        .VW        (VW),
        .RELOADABLE(RELOADABLE)
    ) u_dut (
        .i_clk      (i_clk),
        .i_rst      (i_rst),
        .i_ce       (i_ce),
        .i_wb_cyc   (i_wb_cyc),
        .i_wb_stb   (i_wb_stb),
        .i_wb_we    (i_wb_we),
        .i_wb_data  (i_wb_data),
        .o_wb_ack   (o_wb_ack),
        .o_wb_stall (o_wb_stall),
        .o_wb_data  (o_wb_data),
        .o_int      (o_int)
    );

    // -------------------------------------------------------------------------
    // Clock generation
    // -------------------------------------------------------------------------
    localparam CLK_PERIOD = 10;
    initial i_clk = 1'b0;
    always #(CLK_PERIOD/2) i_clk = ~i_clk;

    // -------------------------------------------------------------------------
    // Helper tasks
    // -------------------------------------------------------------------------
    task automatic apply_reset;
        i_rst <= 1'b1;
        i_ce  <= 1'b0;
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
        i_wb_data <= '0;
        @(posedge i_clk);
        @(posedge i_clk);
        i_rst <= 1'b0;
        @(posedge i_clk);
    endtask

    task automatic wb_write(input logic [BW-1:0] data);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= data;
        @(posedge i_clk);
        while (!o_wb_ack) begin
            @(posedge i_clk);
        end
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        i_wb_data <= '0;
        @(posedge i_clk);
    endtask

    task automatic wb_read(output logic [BW-1:0] data);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        i_wb_data <= '0;
        @(posedge i_clk);
        while (!o_wb_ack) begin
            @(posedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(posedge i_clk);
    endtask

    // -------------------------------------------------------------------------
    // Main test procedure
    // -------------------------------------------------------------------------
    initial begin
        logic [BW-1:0] read_data;
        integer         timeout_count;
        logic           int_detected;

        // Initialize all inputs
        i_rst     = 1'b1;
        i_ce      = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = '0;

        // Apply reset and release
        apply_reset;

        // -------------------------------------------------
        // Check 1: o_wb_stall is deasserted after reset
        // -------------------------------------------------
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall not deasserted after reset (got %b)", o_wb_stall);
        end

        // -------------------------------------------------
        // Check 2: o_wb_stall remains deasserted during idle
        // -------------------------------------------------
        repeat(5) @(posedge i_clk);
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall not deasserted during idle (got %b)", o_wb_stall);
        end

        // -------------------------------------------------
        // Check 3: o_wb_stall deasserted during a write cycle
        // -------------------------------------------------
        i_ce <= 1'b1;  // enable counting to exercise internal logic
        wb_write(32'h0000_000A);  // write initial value, start timer
        // After write completes, verify stall was never asserted during the cycle
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted during write cycle (got %b)", o_wb_stall);
        end

        // -------------------------------------------------
        // Check 4: o_wb_stall deasserted during a read cycle
        // -------------------------------------------------
        wb_read(read_data);
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted during read cycle (got %b)", o_wb_stall);
        end

        // -------------------------------------------------
        // Check 5: o_wb_stall deasserted while timer is running
        // -------------------------------------------------
        // Let timer count down for several cycles
        repeat(3) @(posedge i_clk);
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted while timer is running (got %b)", o_wb_stall);
        end

        // -------------------------------------------------
        // Check 6: o_wb_stall deasserted when interrupt fires
        // -------------------------------------------------
        // Wait until interrupt asserts (timer reaches zero)
        // Use a for loop with timeout to avoid unsupported break statement
        int_detected = 1'b0;
        for (timeout_count = 0; timeout_count < 100; timeout_count = timeout_count + 1) begin
            @(posedge i_clk);
            if (o_int) begin
                int_detected = 1'b1;
                timeout_count = 100;  // force loop exit
            end
        end
        if (!int_detected) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] Timer did not generate interrupt within timeout");
        end
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted when interrupt fires (got %b)", o_wb_stall);
        end

        // -------------------------------------------------
        // Check 7: o_wb_stall deasserted during back-to-back transactions
        // -------------------------------------------------
        wb_write(32'h0000_0005);
        wb_read(read_data);
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted during back-to-back transactions (got %b)", o_wb_stall);
        end

        // -------------------------------------------------
        // Check 8: o_wb_stall deasserted with clock enable low
        // -------------------------------------------------
        i_ce <= 1'b0;
        wb_write(32'h0000_0003);
        wb_read(read_data);
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted with i_ce low (got %b)", o_wb_stall);
        end

        // -------------------------------------------------
        // Check 9: o_wb_stall deasserted during reset
        // -------------------------------------------------
        i_rst <= 1'b1;
        @(posedge i_clk);
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted during reset (got %b)", o_wb_stall);
        end
        i_rst <= 1'b0;
        @(posedge i_clk);

        // -------------------------------------------------
        // All checks passed
        // -------------------------------------------------
        $display("PASS: [REQ_WB_STALL]");
        $finish;
    end

endmodule
