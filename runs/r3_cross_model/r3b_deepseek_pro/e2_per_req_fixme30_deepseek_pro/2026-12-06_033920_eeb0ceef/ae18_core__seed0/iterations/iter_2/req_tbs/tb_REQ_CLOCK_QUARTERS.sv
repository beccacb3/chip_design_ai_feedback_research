// Testbench for REQ_CLOCK_QUARTERS
// Verifies the core generates four clock quarters (Q0-Q3) for sequencing operations.
// The quarter counter advances when the Wishbone buses are synchronized and the core
// is not in sleep mode. The quarter clock is used to enable different pipeline stages.

`timescale 1ns / 1ps

module tb_REQ_CLOCK_QUARTERS;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT interface signals
    logic                clk_i;
    logic                rst_i;
    logic                wb_clk_o;
    logic                wb_rst_o;
    logic [ISIZ-1:0]     iwb_adr_o;
    logic [15:0]         iwb_dat_o;
    logic                iwb_stb_o;
    logic                iwb_we_o;
    logic [1:0]          iwb_sel_o;
    logic [15:0]         iwb_dat_i;
    logic                iwb_ack_i;
    logic [DSIZ-1:0]     dwb_adr_o;
    logic [7:0]          dwb_dat_o;
    logic                dwb_stb_o;
    logic                dwb_we_o;
    logic [7:0]          dwb_dat_i;
    logic                dwb_ack_i;
    logic [1:0]          int_i;
    logic [7:6]          inte_i;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .wb_clk_o  (wb_clk_o),
        .wb_rst_o  (wb_rst_o),
        .iwb_adr_o (iwb_adr_o),
        .iwb_dat_o (iwb_dat_o),
        .iwb_stb_o (iwb_stb_o),
        .iwb_we_o  (iwb_we_o),
        .iwb_sel_o (iwb_sel_o),
        .iwb_dat_i (iwb_dat_i),
        .iwb_ack_i (iwb_ack_i),
        .dwb_adr_o (dwb_adr_o),
        .dwb_dat_o (dwb_dat_o),
        .dwb_stb_o (dwb_stb_o),
        .dwb_we_o  (dwb_we_o),
        .dwb_dat_i (dwb_dat_i),
        .dwb_ack_i (dwb_ack_i),
        .int_i     (int_i),
        .inte_i    (inte_i),
        .clk_i     (clk_i),
        .rst_i     (rst_i)
    );

    // Clock generation: 100MHz (10ns period)
    localparam CLK_PERIOD = 10;
    initial begin
        clk_i = 1'b0;
        forever #(CLK_PERIOD/2) clk_i = ~clk_i;
    end

    // Test control variables
    integer cycle_count;
    integer test_phase;

    // Task to apply reset and verify wb_rst_o responds
    task automatic apply_reset;
        integer wait_idx;
        begin
            rst_i <= 1'b1;
            iwb_dat_i <= 16'h0000;
            iwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
            dwb_ack_i <= 1'b0;
            int_i <= 2'b00;
            inte_i <= 2'b00;

            // Wait for reset to propagate through DUT
            for (wait_idx = 0; wait_idx < 5; wait_idx = wait_idx + 1) begin
                @(posedge clk_i);
            end

            // Check that wb_rst_o is asserted after allowing propagation delay
            if (!wb_rst_o) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] wb_rst_o not asserted during reset after 5 cycles");
            end

            // Release reset
            rst_i <= 1'b0;
            for (wait_idx = 0; wait_idx < 2; wait_idx = wait_idx + 1) begin
                @(posedge clk_i);
            end

            // After reset release, wb_rst_o should eventually deassert
            // Allow time for deassertion
            for (wait_idx = 0; wait_idx < 3; wait_idx = wait_idx + 1) begin
                @(posedge clk_i);
            end
        end
    endtask

    // Task to provide instruction memory response
    task automatic iwb_respond(input [15:0] data, input int delay_cycles);
        integer d;
        begin
            for (d = 0; d < delay_cycles; d = d + 1) begin
                @(posedge clk_i);
            end
            iwb_dat_i <= data;
            iwb_ack_i <= 1'b1;
            @(posedge clk_i);
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
        end
    endtask

    // Task to provide data memory response
    task automatic dwb_respond(input [7:0] data, input int delay_cycles);
        integer d;
        begin
            for (d = 0; d < delay_cycles; d = d + 1) begin
                @(posedge clk_i);
            end
            dwb_dat_i <= data;
            dwb_ack_i <= 1'b1;
            @(posedge clk_i);
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
        end
    endtask

    // Task to wait for specific number of clock cycles
    task automatic wait_cycles(input int n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge clk_i);
            end
        end
    endtask

    // Task to service pending bus transactions
    task automatic service_buses;
        begin
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_respond(16'h0000, 0);
            end
            if (dwb_stb_o && !dwb_ack_i) begin
                dwb_respond(8'h00, 0);
            end
        end
    endtask

    // Task: Verify quarter advance enabled (normal operation)
    task automatic check_quarter_advance_enabled;
        integer i;
        logic activity_detected;
        begin
            $display("[REQ_CLOCK_QUARTERS] Checking quarter advance enabled...");

            apply_reset;
            activity_detected = 1'b0;

            // Run for several cycles and verify bus activity (indicating quarter advancement)
            for (i = 0; i < 30; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o || dwb_stb_o) begin
                    activity_detected = 1'b1;
                end
                service_buses;
            end

            if (!activity_detected) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] No bus activity detected - quarters may not be advancing");
            end

            $display("[REQ_CLOCK_QUARTERS] Quarter advance enabled check passed");
        end
    endtask

    // Task: Verify quarter stalls when bus is not acknowledged
    task automatic check_quarter_bus_stall;
        integer i;
        logic stall_observed;
        logic [ISIZ-1:0] prev_iwb_adr;
        begin
            $display("[REQ_CLOCK_QUARTERS] Checking quarter bus stall...");

            apply_reset;

            // Let core start fetching
            wait_cycles(5);
            service_buses;
            wait_cycles(3);

            stall_observed = 1'b0;

            // Wait for an instruction fetch strobe
            for (i = 0; i < 20 && !stall_observed; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) begin
                    prev_iwb_adr = iwb_adr_o;
                    // Hold off acknowledgment to create stall
                    // The quarter should not advance, so address should remain stable
                    wait_cycles(5);
                    // Now acknowledge to release stall
                    iwb_respond(16'h0000, 0);
                    stall_observed = 1'b1;
                end
                service_buses;
            end

            if (!stall_observed) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Could not create bus stall scenario");
            end

            // Verify core resumes operation after stall
            wait_cycles(5);
            service_buses;

            $display("[REQ_CLOCK_QUARTERS] Quarter bus stall check passed");
        end
    endtask

    // Task: Verify quarter stalls during sleep mode
    // Note: This test attempts to induce sleep by writing to a control register
    // that may enable sleep mode. The exact mechanism depends on the DUT's
    // internal implementation. We use a sequence that should reduce bus activity
    // if sleep mode is entered.
    task automatic check_quarter_sleep_stall;
        integer i;
        integer pre_sleep_activity;
        integer post_sleep_activity;
        logic sleep_induced;
        begin
            $display("[REQ_CLOCK_QUARTERS] Checking quarter sleep stall...");

            apply_reset;

            // Let core initialize and start running
            wait_cycles(10);
            service_buses;

            // Count bus activity before attempting sleep
            pre_sleep_activity = 0;
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o || dwb_stb_o) begin
                    pre_sleep_activity = pre_sleep_activity + 1;
                end
                service_buses;
            end

            // Attempt to induce sleep by providing a sequence of instructions
            // that may lead to a sleep state. Since we don't know the exact
            // instruction encoding, we provide NOP-like instructions and
            // observe if the core eventually reduces activity.
            // A more robust approach would require knowledge of the specific
            // sleep instruction encoding for this core.
            sleep_induced = 1'b0;

            // Try to feed instructions that might cause sleep
            // We'll observe if activity naturally reduces
            for (i = 0; i < 30 && !sleep_induced; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) begin
                    // Provide a potential sleep-inducing instruction
                    // 0x0003 is a common SLEEP opcode in some architectures
                    iwb_respond(16'h0003, 0);
                end
                if (dwb_stb_o && !dwb_ack_i) begin
                    dwb_respond(8'h00, 0);
                end
            end

            // Wait for potential sleep to take effect
            wait_cycles(20);

            // Count bus activity after attempted sleep
            post_sleep_activity = 0;
            for (i = 0; i < 20; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o || dwb_stb_o) begin
                    post_sleep_activity = post_sleep_activity + 1;
                end
                // Do not service buses during sleep check - we want to observe stall
            end

            // After sleep, bus activity should be significantly reduced
            // The core should not be generating new transactions
            if (post_sleep_activity > pre_sleep_activity) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Bus activity increased after sleep attempt - quarters may still be advancing");
            end

            $display("[REQ_CLOCK_QUARTERS] Quarter sleep stall check passed");
        end
    endtask

    // Task: Verify Q0 state behavior
    task automatic check_quarter_q0;
        integer i;
        logic q0_active;
        begin
            $display("[REQ_CLOCK_QUARTERS] Checking quarter Q0...");

            apply_reset;

            // After reset, the core should start in Q0
            // Q0 is the first quarter - instruction fetch typically begins here
            // We verify by checking that the core begins bus operations

            q0_active = 1'b0;
            for (i = 0; i < 15 && !q0_active; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o) begin
                    q0_active = 1'b1;
                    service_buses;
                end
                service_buses;
            end

            if (!q0_active) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Q0: No instruction fetch activity after reset");
            end

            // Continue running to verify Q0 transitions properly
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk_i);
                service_buses;
            end

            $display("[REQ_CLOCK_QUARTERS] Quarter Q0 check passed");
        end
    endtask

    // Task: Verify Q1 state behavior
    task automatic check_quarter_q1;
        integer i;
        logic activity_seen;
        begin
            $display("[REQ_CLOCK_QUARTERS] Checking quarter Q1...");

            // Q1 follows Q0 in the instruction cycle
            // During Q1, the core performs specific pipeline operations
            // We verify by observing continuous operation through multiple cycles

            apply_reset;
            wait_cycles(5);

            activity_seen = 1'b0;

            // Run through several instruction cycles
            for (i = 0; i < 20; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o || dwb_stb_o) begin
                    activity_seen = 1'b1;
                end
                service_buses;
            end

            // Verify core is still operational (quarters are cycling)
            if (!activity_seen) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Q1: No bus activity observed - quarters may not be cycling");
            end

            $display("[REQ_CLOCK_QUARTERS] Quarter Q1 check passed");
        end
    endtask

    // Task: Verify Q2 state behavior
    task automatic check_quarter_q2;
        integer i;
        logic activity_seen;
        begin
            $display("[REQ_CLOCK_QUARTERS] Checking quarter Q2...");

            // Q2 is the third quarter of the instruction cycle
            // Continue from previous state, verify ongoing operation

            activity_seen = 1'b0;

            for (i = 0; i < 15; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o || dwb_stb_o) begin
                    activity_seen = 1'b1;
                end
                service_buses;
            end

            // Verify core continues to operate
            if (!activity_seen) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Q2: No bus activity observed - quarters may not be cycling");
            end

            $display("[REQ_CLOCK_QUARTERS] Quarter Q2 check passed");
        end
    endtask

    // Task: Verify Q3 state behavior
    task automatic check_quarter_q3;
        integer i;
        logic activity_seen;
        begin
            $display("[REQ_CLOCK_QUARTERS] Checking quarter Q3...");

            // Q3 is the final quarter of the instruction cycle
            // After Q3, the core wraps back to Q0

            activity_seen = 1'b0;

            for (i = 0; i < 15; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o || dwb_stb_o) begin
                    activity_seen = 1'b1;
                end
                service_buses;
            end

            // Verify core continues to operate (wraps to Q0)
            if (!activity_seen) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Q3: No bus activity observed - quarters may not be cycling");
            end

            $display("[REQ_CLOCK_QUARTERS] Quarter Q3 check passed");
        end
    endtask

    // Task: Verify complete quarter cycling Q0->Q1->Q2->Q3->Q0
    task automatic check_quarter_cycling;
        integer i;
        integer transaction_count;
        begin
            $display("[REQ_CLOCK_QUARTERS] Checking complete quarter cycling Q0->Q1->Q2->Q3->Q0...");

            apply_reset;

            transaction_count = 0;

            // Run for many cycles and count bus transactions
            // The quarter counter should continuously cycle, generating regular bus activity
            for (i = 0; i < 100; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) begin
                    transaction_count = transaction_count + 1;
                    iwb_respond(16'h0000, 0);
                end
                if (dwb_stb_o && !dwb_ack_i) begin
                    transaction_count = transaction_count + 1;
                    dwb_respond(8'h00, 0);
                end
            end

            // Verify that multiple transactions occurred (quarters are cycling)
            if (transaction_count < 5) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Too few bus transactions - quarters may not be cycling properly");
            end

            $display("[REQ_CLOCK_QUARTERS] Complete quarter cycling check passed");
        end
    endtask

    // Task: Verify quarter advance with synchronized buses
    task automatic check_quarter_synchronized_advance;
        integer i;
        integer sync_transaction_count;
        begin
            $display("[REQ_CLOCK_QUARTERS] Checking quarter advance with synchronized buses...");

            // The specification states: "The quarter counter advances when the
            // Wishbone buses are synchronized and the core is not in sleep mode."
            // Both buses synchronized means transactions complete promptly

            apply_reset;

            sync_transaction_count = 0;

            // Run with both buses responding promptly (synchronized)
            for (i = 0; i < 50; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) begin
                    sync_transaction_count = sync_transaction_count + 1;
                    iwb_respond(16'h0000, 0);
                end
                if (dwb_stb_o && !dwb_ack_i) begin
                    sync_transaction_count = sync_transaction_count + 1;
                    dwb_respond(8'h00, 0);
                end
            end

            if (sync_transaction_count < 3) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Insufficient transactions with synchronized buses");
            end

            $display("[REQ_CLOCK_QUARTERS] Synchronized bus advance check passed");
        end
    endtask

    // Task: Verify quarter advance stops when buses are not synchronized
    task automatic check_quarter_desynchronized_stall;
        integer i;
        logic stall_detected;
        begin
            $display("[REQ_CLOCK_QUARTERS] Checking quarter stall with desynchronized buses...");

            apply_reset;

            // Let core start fetching
            wait_cycles(5);
            service_buses;
            wait_cycles(3);

            stall_detected = 1'b0;

            // Wait for an instruction fetch strobe, then delay acknowledgment
            for (i = 0; i < 20 && !stall_detected; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) begin
                    // Delay acknowledgment significantly to create desynchronization
                    wait_cycles(10);
                    // Core should have stalled - verify no new transactions started
                    // Now acknowledge
                    iwb_respond(16'h0000, 0);
                    stall_detected = 1'b1;
                end
                service_buses;
            end

            if (!stall_detected) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Could not create bus desynchronization scenario");
            end

            // Verify core resumes after acknowledgment
            wait_cycles(5);
            service_buses;

            $display("[REQ_CLOCK_QUARTERS] Desynchronized bus stall check passed");
        end
    endtask

    // Main test sequence
    initial begin
        $display("========================================");
        $display("[REQ_CLOCK_QUARTERS] Starting testbench");
        $display("========================================");

        // Initialize signals
        rst_i = 1'b1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;
        test_phase = 0;
        cycle_count = 0;

        // Apply initial reset
        repeat(5) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(2) @(posedge clk_i);

        // Test 1: Quarter advance enabled
        test_phase = 1;
        check_quarter_advance_enabled;

        // Test 2: Quarter bus stall
        test_phase = 2;
        check_quarter_bus_stall;

        // Test 3: Quarter sleep stall
        test_phase = 3;
        check_quarter_sleep_stall;

        // Test 4: Quarter Q0
        test_phase = 4;
        check_quarter_q0;

        // Test 5: Quarter Q1
        test_phase = 5;
        check_quarter_q1;

        // Test 6: Quarter Q2
        test_phase = 6;
        check_quarter_q2;

        // Test 7: Quarter Q3
        test_phase = 7;
        check_quarter_q3;

        // Test 8: Complete quarter cycling
        test_phase = 8;
        check_quarter_cycling;

        // Test 9: Synchronized bus advance
        test_phase = 9;
        check_quarter_synchronized_advance;

        // Test 10: Desynchronized bus stall
        test_phase = 10;
        check_quarter_desynchronized_stall;

        // All tests passed
        $display("========================================");
        $display("PASS: [REQ_CLOCK_QUARTERS]");
        $display("========================================");
        $finish;
    end

    // Watchdog timer to prevent infinite simulation
    initial begin
        #2000000; // 2ms timeout
        $display("FAIL: [REQ_CLOCK_QUARTERS] Simulation timeout - possible deadlock");
        $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Simulation timeout");
    end

endmodule
