// Testbench for REQ_TIMER_VALUE_LOAD
// Verifies that the timer value is loaded from Wishbone write data
// on any write operation, regardless of auto-reload flag.

`timescale 1ns / 1ps

module tb_REQ_TIMER_VALUE_LOAD;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    reg                     i_clk;
    reg                     i_rst;
    reg                     i_ce;
    reg                     i_wb_cyc;
    reg                     i_wb_stb;
    reg                     i_wb_we;
    reg     [(BW-1):0]      i_wb_data;
    wire                    o_wb_ack;
    wire                    o_wb_stall;
    wire    [(BW-1):0]      o_wb_data;
    wire                    o_int;

    // Expected state tracking
    reg     [(BW-1):0]      expected_timer_value;
    reg                     expected_auto_reload;
    reg     [(BW-1):0]      expected_reload_value;
    reg                     expected_running;
    reg                     expected_o_int;

    // Temporary variables for bit-select operations
    reg     [(BW-1):0]      temp_data;
    reg     [255:0]         msg_str;

    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) i_clk = ~i_clk;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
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

    // Task: Perform a Wishbone write operation
    task wb_write;
        input [(BW-1):0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = data;
            @(negedge i_clk);
            // Wait for acknowledge
            while (!o_wb_ack) begin
                @(negedge i_clk);
            end
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Task: Perform a Wishbone read operation
    task wb_read;
        output [(BW-1):0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b0;
            @(negedge i_clk);
            // Wait for acknowledge
            while (!o_wb_ack) begin
                @(negedge i_clk);
            end
            data = o_wb_data;
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Task: Apply reset
    task apply_reset;
        begin
            i_rst = 1'b1;
            @(negedge i_clk);
            @(negedge i_clk);
            i_rst = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Task: Check timer value via readback
    task check_timer_value;
        input [(BW-1):0] expected_val;
        input [255:0]    context;
        reg [(BW-1):0]   read_val;
        begin
            wb_read(read_val);
            if (read_val !== expected_val) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] %s: Timer value mismatch. Expected 0x%08h, got 0x%08h",
                       context, expected_val, read_val);
            end
        end
    endtask

    // Task: Check interrupt state
    task check_interrupt;
        input             expected_int;
        input [255:0]     context;
        begin
            @(negedge i_clk);
            if (o_int !== expected_int) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] %s: Interrupt mismatch. Expected %b, got %b",
                       context, expected_int, o_int);
            end
        end
    endtask

    // Task: Wait for specified number of clock cycles
    task wait_clocks;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(negedge i_clk);
            end
        end
    endtask

    // Task: Verify timer counts down correctly from loaded value
    task verify_countdown;
        input [(BW-1):0] start_val;
        input [255:0]    context;
        reg [(BW-1):0]   expected;
        integer          i;
        begin
            expected = start_val;
            // Check initial value
            $sformat(msg_str, "%s - initial", context);
            check_timer_value(expected, msg_str);

            // Let it count down a few steps
            for (i = 0; i < 5 && expected > 0; i = i + 1) begin
                @(negedge i_clk);
                expected = expected - 1;
                $sformat(msg_str, "%s - step %0d", context, i);
                check_timer_value(expected, msg_str);
            end
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_rst     = 1'b0;
        i_ce      = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = {BW{1'b0}};

        expected_timer_value  = {BW{1'b0}};
        expected_auto_reload  = 1'b0;
        expected_reload_value = {BW{1'b0}};
        expected_running      = 1'b0;
        expected_o_int        = 1'b0;

        // Apply reset
        apply_reset();

        // Enable clock enable for counting
        i_ce = 1'b1;

        // =====================================================================
        // Test 1: load_timer_value
        // Description: Load the timer value from Wishbone write data.
        // On any write operation, the timer value is set to the lower bits
        // of the written data, regardless of the auto-reload flag.
        // =====================================================================
        $display("Test 1: load_timer_value - Loading timer with 0xDEADBEEF");
        wb_write(32'hDEADBEEF);
        expected_timer_value = 32'hDEADBEEF;
        // Auto-reload flag is MSB of written data when RELOADABLE=1
        temp_data = 32'hDEADBEEF;
        expected_auto_reload = temp_data[BW-1];
        expected_reload_value = 32'hDEADBEEF;
        expected_running = 1'b1; // Write starts the timer

        // Verify timer value via readback
        check_timer_value(expected_timer_value, "load_timer_value after write");

        // Verify timer counts down from loaded value
        verify_countdown(expected_timer_value, "load_timer_value countdown");

        // =====================================================================
        // Test 2: load_zero_value
        // Description: Load zero into the timer value.
        // =====================================================================
        $display("Test 2: load_zero_value - Loading timer with 0x00000000");
        wb_write(32'h00000000);
        expected_timer_value = 32'h00000000;
        temp_data = 32'h00000000;
        expected_auto_reload = temp_data[BW-1];
        expected_reload_value = 32'h00000000;
        expected_running = 1'b1; // Write starts the timer

        // Verify timer value via readback
        check_timer_value(expected_timer_value, "load_zero_value after write");

        // Since timer is zero, interrupt should be asserted
        check_interrupt(1'b1, "load_zero_value interrupt after zero load");

        // =====================================================================
        // Test 3: Load with auto-reload flag set (MSB=1)
        // Description: Verify that timer value is still loaded correctly
        // even when auto-reload flag is set.
        // =====================================================================
        $display("Test 3: Load with auto-reload flag set - 0x80000042");
        wb_write(32'h80000042);
        expected_timer_value = 32'h80000042;
        temp_data = 32'h80000042;
        expected_auto_reload = temp_data[BW-1];
        expected_reload_value = 32'h80000042;
        expected_running = 1'b1;

        // Verify timer value via readback
        check_timer_value(expected_timer_value, "auto-reload set after write");

        // Verify timer counts down from loaded value
        verify_countdown(expected_timer_value, "auto-reload set countdown");

        // =====================================================================
        // Test 4: Load with auto-reload flag clear (MSB=0)
        // Description: Verify that timer value is still loaded correctly
        // even when auto-reload flag is clear.
        // =====================================================================
        $display("Test 4: Load with auto-reload flag clear - 0x0000ABCD");
        wb_write(32'h0000ABCD);
        expected_timer_value = 32'h0000ABCD;
        temp_data = 32'h0000ABCD;
        expected_auto_reload = temp_data[BW-1];
        expected_reload_value = 32'h0000ABCD;
        expected_running = 1'b1;

        // Verify timer value via readback
        check_timer_value(expected_timer_value, "auto-reload clear after write");

        // Verify timer counts down from loaded value
        verify_countdown(expected_timer_value, "auto-reload clear countdown");

        // =====================================================================
        // Test 5: Multiple consecutive writes
        // Description: Verify that each write correctly updates the timer value.
        // =====================================================================
        $display("Test 5: Multiple consecutive writes");
        wb_write(32'h00000010);
        expected_timer_value = 32'h00000010;
        temp_data = 32'h00000010;
        expected_auto_reload = temp_data[BW-1];
        expected_reload_value = 32'h00000010;
        expected_running = 1'b1;
        check_timer_value(expected_timer_value, "consecutive write 1");

        wb_write(32'h00000020);
        expected_timer_value = 32'h00000020;
        temp_data = 32'h00000020;
        expected_auto_reload = temp_data[BW-1];
        expected_reload_value = 32'h00000020;
        expected_running = 1'b1;
        check_timer_value(expected_timer_value, "consecutive write 2");

        wb_write(32'h00000030);
        expected_timer_value = 32'h00000030;
        temp_data = 32'h00000030;
        expected_auto_reload = temp_data[BW-1];
        expected_reload_value = 32'h00000030;
        expected_running = 1'b1;
        check_timer_value(expected_timer_value, "consecutive write 3");

        // =====================================================================
        // Test 6: Load maximum value
        // Description: Verify loading maximum 32-bit value.
        // =====================================================================
        $display("Test 6: Load maximum value - 0xFFFFFFFF");
        wb_write(32'hFFFFFFFF);
        expected_timer_value = 32'hFFFFFFFF;
        temp_data = 32'hFFFFFFFF;
        expected_auto_reload = temp_data[BW-1];
        expected_reload_value = 32'hFFFFFFFF;
        expected_running = 1'b1;
        check_timer_value(expected_timer_value, "max value after write");

        // =====================================================================
        // Test 7: Load value 1 (edge case)
        // Description: Verify loading value 1 and counting to zero.
        // =====================================================================
        $display("Test 7: Load value 1 - 0x00000001");
        wb_write(32'h00000001);
        expected_timer_value = 32'h00000001;
        temp_data = 32'h00000001;
        expected_auto_reload = temp_data[BW-1];
        expected_reload_value = 32'h00000001;
        expected_running = 1'b1;
        check_timer_value(expected_timer_value, "value 1 after write");

        // Wait one clock for countdown to 0
        @(negedge i_clk);
        expected_timer_value = 32'h00000000;
        check_timer_value(expected_timer_value, "value 1 after one count");
        check_interrupt(1'b1, "value 1 interrupt after reaching zero");

        // =====================================================================
        // Test 8: Write while timer is running
        // Description: Verify that writing while timer is running
        // correctly updates the timer value.
        // =====================================================================
        $display("Test 8: Write while timer is running");
        wb_write(32'h00000064); // 100 decimal
        expected_timer_value = 32'h00000064;
        temp_data = 32'h00000064;
        expected_auto_reload = temp_data[BW-1];
        expected_reload_value = 32'h00000064;
        expected_running = 1'b1;
        check_timer_value(expected_timer_value, "running write initial");

        // Let it count down a bit
        wait_clocks(3);
        expected_timer_value = expected_timer_value - 3;
        check_timer_value(expected_timer_value, "running write after 3 counts");

        // Write new value while running
        wb_write(32'h000000C8); // 200 decimal
        expected_timer_value = 32'h000000C8;
        temp_data = 32'h000000C8;
        expected_auto_reload = temp_data[BW-1];
        expected_reload_value = 32'h000000C8;
        expected_running = 1'b1;
        check_timer_value(expected_timer_value, "running write new value");

        // =====================================================================
        // Test 9: Write with clock enable deasserted
        // Description: Verify that timer value is loaded correctly
        // even when clock enable is deasserted.
        // =====================================================================
        $display("Test 9: Write with clock enable deasserted");
        i_ce = 1'b0;
        wb_write(32'h00000500);
        expected_timer_value = 32'h00000500;
        temp_data = 32'h00000500;
        expected_auto_reload = temp_data[BW-1];
        expected_reload_value = 32'h00000500;
        expected_running = 1'b1;
        check_timer_value(expected_timer_value, "ce deasserted after write");

        // Wait a few clocks - value should not change since ce=0
        wait_clocks(5);
        check_timer_value(expected_timer_value, "ce deasserted no count");

        // Re-enable clock enable
        i_ce = 1'b1;

        // =====================================================================
        // Test 10: Write after reset
        // Description: Verify that timer value is loaded correctly after reset.
        // =====================================================================
        $display("Test 10: Write after reset");
        apply_reset();
        i_ce = 1'b1;
        wb_write(32'h00000AAA);
        expected_timer_value = 32'h00000AAA;
        temp_data = 32'h00000AAA;
        expected_auto_reload = temp_data[BW-1];
        expected_reload_value = 32'h00000AAA;
        expected_running = 1'b1;
        check_timer_value(expected_timer_value, "after reset write");

        // =====================================================================
        // All tests passed
        // =====================================================================
        $display("PASS: [REQ_TIMER_VALUE_LOAD]");
        $finish;
    end

endmodule
