module tb_REQ_INTERRUPT_GENERATION;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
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

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Task: Perform a Wishbone write operation
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Perform a Wishbone read operation
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(negedge i_clk);
    endtask

    // Task: Check interrupt state
    task automatic check_int(input logic expected, input string reason);
        if (o_int !== expected) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt check failed: %s. Expected %b, got %b", reason, expected, o_int);
        end
    endtask

    // Task: Reset the DUT
    task automatic do_reset();
        i_rst = 1'b1;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;
        wait_cycles(2);
        i_rst = 1'b0;
        wait_cycles(2);
    endtask

    // Task: Start timer by writing reload value with auto_reload=0
    // The write operation sets the initial countdown value and starts the timer
    task automatic start_timer(input logic [VW-1:0] reload_val);
        // auto_reload = 0 (MSB=0), reload_value in lower bits
        wb_write({1'b0, reload_val});
    endtask

    // Task: Wait for interrupt to assert with timeout
    task automatic wait_for_interrupt(input int timeout_cycles);
        int cnt;
        cnt = 0;
        while (cnt < timeout_cycles) begin
            @(negedge i_clk);
            if (o_int === 1'b1) begin
                return;
            end
            cnt = cnt + 1;
        end
        $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Timeout waiting for interrupt assertion after %0d cycles", timeout_cycles);
    endtask

    // Main test sequence
    initial begin
        // Local variables
        logic [BW-1:0] read_data;
        logic [VW-1:0] reload_val;
        int cycle_count;

        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Apply reset
        do_reset();

        // Verify interrupt is cleared after reset
        check_int(1'b0, "Interrupt should be cleared after reset");

        // ============================================
        // Scenario: interrupt_asserted
        // Description: Generates an interrupt when the running timer reaches
        //              its terminal count with clock enable asserted.
        // ============================================
        $display("Test: interrupt_asserted");

        // Ensure CE is low before starting
        i_ce = 1'b0;
        wait_cycles(2);

        // Configure timer: set reload value to 3, disable auto-reload (MSB=0)
        // Write data: bit[VW] = auto_reload, bits[VW-1:0] = reload_value
        // For BW=32, VW=31. MSB is bit 31.
        // auto_reload = 0, reload_value = 3
        reload_val = 31'd3;
        start_timer(reload_val);

        // Timer is now loaded with 3 and running. Enable clock enable to allow counting.
        i_ce = 1'b1;

        // Timer should count down: 3, 2, 1, 0 -> interrupt at 0
        // Wait for interrupt with sufficient timeout
        wait_for_interrupt(20);

        // Check interrupt is asserted
        check_int(1'b1, "Interrupt should be asserted when timer reaches zero");

        // ============================================
        // Scenario: interrupt_cleared_reset
        // Description: Reset clears the interrupt.
        // ============================================
        $display("Test: interrupt_cleared_reset");

        // Apply reset while interrupt is asserted
        i_rst = 1'b1;
        wait_cycles(2);
        i_rst = 1'b0;
        wait_cycles(2);

        // Check interrupt is cleared
        check_int(1'b0, "Interrupt should be cleared after reset");

        // ============================================
        // Scenario: interrupt_cleared_no_ce
        // Description: Disabled clock enable clears the interrupt.
        // ============================================
        $display("Test: interrupt_cleared_no_ce");

        // Ensure timer is stopped and interrupt is cleared
        i_ce = 1'b0;
        wait_cycles(2);

        // Write to set reload value to 2, auto_reload=0
        reload_val = 31'd2;
        start_timer(reload_val);

        // Enable clock enable to start countdown
        i_ce = 1'b1;
        wait_for_interrupt(20);

        // Verify interrupt is asserted
        check_int(1'b1, "Interrupt should be asserted after countdown to zero");

        // Now disable clock enable
        i_ce = 1'b0;
        wait_cycles(2);

        // Check interrupt is cleared
        check_int(1'b0, "Interrupt should be cleared when clock enable is deasserted");

        // ============================================
        // Additional corner case: Interrupt stays asserted with CE high and no write
        // ============================================
        $display("Test: interrupt_remains_asserted_with_ce");

        // Re-enable CE and set timer to generate interrupt
        i_ce = 1'b0;
        wait_cycles(2);
        reload_val = 31'd1;
        start_timer(reload_val);
        i_ce = 1'b1;
        wait_for_interrupt(20);

        check_int(1'b1, "Interrupt should be asserted");

        // Keep CE high, interrupt should remain asserted
        // Specification: "The RTL does not directly clear the interrupt on every Wishbone write."
        wait_cycles(5);
        check_int(1'b1, "Interrupt should remain asserted while CE is high and no reset");

        // ============================================
        // Additional corner case: Write does not clear interrupt
        // ============================================
        $display("Test: write_does_not_clear_interrupt");

        // Perform a write while interrupt is asserted and CE is high
        wb_write({1'b0, 31'd5});
        // According to spec: "The RTL does not directly clear the interrupt on every Wishbone write."
        // So interrupt should still be asserted if CE remains high.
        check_int(1'b1, "Interrupt should not be cleared by Wishbone write when CE is high");

        // Now disable CE to clear interrupt
        i_ce = 1'b0;
        wait_cycles(2);
        check_int(1'b0, "Interrupt should be cleared after CE deassertion");

        // ============================================
        // Additional corner case: Verify timer counts down correctly
        // ============================================
        $display("Test: verify_countdown_sequence");

        i_ce = 1'b0;
        wait_cycles(2);
        do_reset();

        // Set reload value to 5
        reload_val = 31'd5;
        start_timer(reload_val);
        i_ce = 1'b1;

        // Read back after a few cycles to verify countdown
        wait_cycles(2);
        wb_read(read_data);
        // After 2 cycles with CE=1, value should be less than 5
        if (read_data[VW-1:0] >= 31'd5) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Timer did not count down. Read value: %0d, expected < 5", read_data[VW-1:0]);
        end

        // Wait for interrupt
        wait_for_interrupt(20);
        check_int(1'b1, "Interrupt should be asserted after full countdown from 5");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_INTERRUPT_GENERATION]");
        $finish;
    end

endmodule
