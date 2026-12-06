module tb_REQ_INTERRUPT_GENERATION;

    // DUT parameters
    localparam BW = 32;
    localparam RELOADABLE = 1;

    // Testbench signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation: 10 time units period
    always #5 i_clk = ~i_clk;

    // Task: Perform a Wishbone write operation
    // Drive signals on posedge to avoid races with DUT sampling
    task automatic wb_write(input logic [BW-1:0] data);
        @(posedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(posedge i_clk);
        // Wait for acknowledge
        while (!o_wb_ack) begin
            @(posedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(posedge i_clk);
    endtask

    // Task: Perform a Wishbone read operation
    task automatic wb_read(output logic [BW-1:0] data);
        @(posedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(posedge i_clk);
        // Wait for acknowledge
        while (!o_wb_ack) begin
            @(posedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(posedge i_clk);
    endtask

    // Task: Wait for a specified number of clock cycles
    task automatic wait_clks(input int num);
        repeat (num) @(posedge i_clk);
    endtask

    // Task: Initialize the DUT with reset
    task automatic init_dut();
        i_clk = 1'b0;
        i_rst = 1'b1;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;
        wait_clks(5);
        @(negedge i_clk);
        i_rst = 1'b0;
        wait_clks(2);
    endtask

    // Main test sequence
    initial begin
        logic [BW-1:0] read_data;
        logic [BW-1:0] timer_value;
        int i;

        init_dut();

        // ------------------------------------------------------------
        // Test 1: interrupt_asserted
        // Description: Generates an interrupt when the running timer
        // reaches its terminal count with clock enable asserted.
        // ------------------------------------------------------------
        $display("Test 1: interrupt_asserted");

        // Configure timer: set value to 5, auto-reload disabled
        // MSB of data controls auto_reload when RELOADABLE=1
        // data = {1'b0, 31'd5} = 32'h0000_0005
        wb_write(32'h0000_0005);

        // Verify the write was successful by reading back
        wb_read(read_data);
        if (read_data !== 32'h0000_0005) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_asserted: write verification failed, expected 0x00000005, got 0x%08h", read_data);
        end

        // Enable clock enable and let timer run
        @(posedge i_clk);
        i_ce = 1'b1;

        // Timer should count down: 5,4,3,2,1,0 -> interrupt at 0
        // Wait enough cycles for the timer to reach 0 plus some margin
        wait_clks(10);

        // Check interrupt is asserted
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_asserted: o_int not asserted after timer reached zero");
        end

        // Verify timer value is 0
        wb_read(read_data);
        if (read_data !== 32'h0000_0000) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_asserted: timer value not zero after countdown, got 0x%08h", read_data);
        end

        $display("PASS: interrupt_asserted");

        // ------------------------------------------------------------
        // Test 2: interrupt_cleared_reset
        // Description: Reset clears the interrupt.
        // ------------------------------------------------------------
        $display("Test 2: interrupt_cleared_reset");

        // Assert reset
        @(posedge i_clk);
        i_rst = 1'b1;
        wait_clks(2);
        @(negedge i_clk);
        i_rst = 1'b0;
        wait_clks(2);

        // Check interrupt is cleared
        if (o_int !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_cleared_reset: o_int not cleared after reset");
        end

        $display("PASS: interrupt_cleared_reset");

        // ------------------------------------------------------------
        // Test 3: interrupt_cleared_no_ce
        // Description: Disabled clock enable clears the interrupt.
        // ------------------------------------------------------------
        $display("Test 3: interrupt_cleared_no_ce");

        // Re-configure timer and generate interrupt again
        // First, ensure timer is stopped and reset
        @(posedge i_clk);
        i_rst = 1'b1;
        i_ce  = 1'b0;
        wait_clks(2);
        @(negedge i_clk);
        i_rst = 1'b0;
        wait_clks(2);

        // Set timer value to 3
        wb_write(32'h0000_0003);

        // Verify write
        wb_read(read_data);
        if (read_data !== 32'h0000_0003) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_cleared_no_ce: write verification failed, expected 0x00000003, got 0x%08h", read_data);
        end

        // Enable CE and let timer count down to 0
        @(posedge i_clk);
        i_ce = 1'b1;
        wait_clks(10);

        // Verify interrupt is asserted
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_cleared_no_ce: o_int not asserted before CE deassertion");
        end

        // Now deassert clock enable
        @(posedge i_clk);
        i_ce = 1'b0;
        wait_clks(2);

        // Check interrupt is cleared
        if (o_int !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_cleared_no_ce: o_int not cleared after CE deassertion");
        end

        $display("PASS: interrupt_cleared_no_ce");

        // ------------------------------------------------------------
        // Additional corner case: Interrupt stays asserted if CE remains high
        // and no reset or write occurs (spec says reset and disabled CE clear it)
        // ------------------------------------------------------------
        $display("Test 4: interrupt_persists_with_ce_high");

        // Reset
        @(posedge i_clk);
        i_rst = 1'b1;
        i_ce  = 1'b0;
        wait_clks(2);
        @(negedge i_clk);
        i_rst = 1'b0;
        wait_clks(2);

        // Set timer to 2
        wb_write(32'h0000_0002);

        // Verify write
        wb_read(read_data);
        if (read_data !== 32'h0000_0002) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_persists_with_ce_high: write verification failed, expected 0x00000002, got 0x%08h", read_data);
        end

        @(posedge i_clk);
        i_ce = 1'b1;
        wait_clks(10);

        // Interrupt should be asserted
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_persists_with_ce_high: o_int not asserted");
        end

        // Wait a few more cycles with CE still high
        wait_clks(5);

        // Interrupt should still be asserted (spec does not say it auto-clears)
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_persists_with_ce_high: o_int cleared unexpectedly while CE high");
        end

        $display("PASS: interrupt_persists_with_ce_high");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_INTERRUPT_GENERATION]");
        $finish;
    end

endmodule
