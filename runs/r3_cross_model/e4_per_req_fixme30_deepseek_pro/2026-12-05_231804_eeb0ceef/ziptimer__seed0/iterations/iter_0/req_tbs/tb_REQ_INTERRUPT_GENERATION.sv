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
        i_wb_cyc <= 1'b1;
        i_wb_stb <= 1'b1;
        i_wb_we  <= 1'b1;
        i_wb_data <= data;
        @(negedge i_clk);
        // Wait for acknowledge
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Apply reset
    task automatic apply_reset();
        @(negedge i_clk);
        i_rst <= 1'b1;
        @(negedge i_clk);
        i_rst <= 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Wait for a specified number of clock cycles
    task automatic wait_cycles(input int cycles);
        repeat (cycles) @(negedge i_clk);
    endtask

    // Task: Check interrupt state
    task automatic check_int(input logic expected, input string reason);
        if (o_int !== expected) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt %s: expected %b, got %b",
                   reason, expected, o_int);
        end
    endtask

    // Task: Check that interrupt is cleared
    task automatic check_int_cleared(input string reason);
        check_int(1'b0, reason);
    endtask

    // Task: Check that interrupt is asserted
    task automatic check_int_asserted(input string reason);
        check_int(1'b1, reason);
    endtask

    // Initialization
    initial begin
        // Initialize all inputs
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;

        // Apply reset
        apply_reset();

        // After reset, interrupt should be cleared
        check_int_cleared("after reset");

        // =============================================
        // Test 1: interrupt_asserted
        // Description: Generates an interrupt when the running timer reaches
        // its terminal count with clock enable asserted.
        // =============================================

        // Configure timer: set value to 3, disable auto-reload
        // Write data: bit[VW] = 0 (auto_reload disabled), bits[VW-1:0] = 3
        wb_write({1'b0, {(VW-1){1'b0}}, 3'd3});

        // Enable clock enable
        @(negedge i_clk);
        i_ce <= 1'b1;

        // Wait for timer to count down: 3 -> 2 -> 1 -> 0
        // At count 0, interrupt should assert
        wait_cycles(3);
        check_int_asserted("when timer reaches zero with CE asserted");

        // Disable clock enable
        @(negedge i_clk);
        i_ce <= 1'b0;

        // =============================================
        // Test 2: interrupt_cleared_no_ce
        // Description: Disabled clock enable clears the interrupt.
        // =============================================

        // After disabling CE, interrupt should be cleared
        check_int_cleared("after CE deasserted (interrupt_cleared_no_ce)");

        // =============================================
        // Test 3: interrupt_cleared_reset
        // Description: Reset clears the interrupt.
        // =============================================

        // Re-enable CE and set up timer to generate interrupt again
        // First, write a new value to clear any pending state
        wb_write({1'b0, {(VW-1){1'b0}}, 3'd2});

        @(negedge i_clk);
        i_ce <= 1'b1;

        // Wait for timer to count down: 2 -> 1 -> 0
        wait_cycles(2);
        check_int_asserted("before reset test");

        // Apply reset while interrupt is asserted
        apply_reset();

        // After reset, interrupt should be cleared
        check_int_cleared("after reset while interrupt was asserted (interrupt_cleared_reset)");

        // =============================================
        // Additional corner case: interrupt stays asserted if CE remains high
        // and no write occurs (spec says: "Reset and disabled clock enable
        // clear the interrupt. The RTL does not directly clear the interrupt
        // on every Wishbone write.")
        // =============================================

        // Set up timer with auto-reload disabled, value = 1
        wb_write({1'b0, {(VW-1){1'b0}}, 1'd1});

        @(negedge i_clk);
        i_ce <= 1'b1;

        // Wait for timer to reach zero
        wait_cycles(1);
        check_int_asserted("interrupt asserted with CE high, no write");

        // Keep CE high, interrupt should remain asserted
        wait_cycles(2);
        check_int_asserted("interrupt remains asserted while CE high and no write");

        // Now disable CE to clear interrupt
        @(negedge i_clk);
        i_ce <= 1'b0;
        check_int_cleared("interrupt cleared after CE deasserted");

        // =============================================
        // Additional corner case: Write does NOT clear interrupt
        // (spec says: "The RTL does not directly clear the interrupt
        // on every Wishbone write.")
        // =============================================

        // Set up timer with value = 1, CE high
        wb_write({1'b0, {(VW-1){1'b0}}, 1'd1});
        @(negedge i_clk);
        i_ce <= 1'b1;
        wait_cycles(1);
        check_int_asserted("interrupt asserted before write test");

        // Perform a write while interrupt is asserted and CE is high
        wb_write({1'b0, {(VW-1){1'b0}}, 3'd5});

        // According to spec, write does NOT directly clear interrupt
        // But note: the write may start the timer with new value,
        // which could affect interrupt if CE is high.
        // We check that interrupt behavior is consistent with spec.
        // Since CE is still high and timer was reloaded with 5,
        // interrupt should be cleared because timer is no longer at zero
        // (the write sets r_value to new data, and r_running to 1,
        // which means timer is running with new value, so o_int should
        // be deasserted because r_value != 0).
        // Actually, let's verify: after write, r_value = 5, r_running = 1,
        // so o_int should be 0 because timer is not at zero.
        check_int_cleared("after write while interrupt was asserted (write starts timer, clears interrupt indirectly)");

        // =============================================
        // Test with auto-reload enabled: interrupt should assert,
        // then auto-reload, and interrupt should clear briefly
        // (or pulse) depending on implementation.
        // Since spec says interrupt is generated when timer reaches zero,
        // and with auto-reload, timer reloads and continues,
        // interrupt may be a pulse or level. We test that interrupt
        // asserts at zero and then clears when timer reloads.
        // =============================================

        // Disable CE first
        @(negedge i_clk);
        i_ce <= 1'b0;

        // Configure auto-reload enabled, reload value = 2
        wb_write({1'b1, {(VW-1){1'b0}}, 2'd2});

        @(negedge i_clk);
        i_ce <= 1'b1;

        // Wait for timer to count: 2 -> 1 -> 0 (interrupt asserts)
        wait_cycles(2);
        check_int_asserted("interrupt asserted with auto-reload at zero");

        // Next cycle: timer reloads to 2, interrupt should clear
        // because timer is no longer at zero
        @(negedge i_clk);
        check_int_cleared("interrupt cleared after auto-reload");

        // Continue: timer counts 2 -> 1 -> 0, interrupt asserts again
        wait_cycles(2);
        check_int_asserted("interrupt asserted again after second countdown");

        // Disable CE to clear interrupt
        @(negedge i_clk);
        i_ce <= 1'b0;
        check_int_cleared("interrupt cleared after CE deasserted with auto-reload");

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_INTERRUPT_GENERATION]");
        $finish;
    end

endmodule
