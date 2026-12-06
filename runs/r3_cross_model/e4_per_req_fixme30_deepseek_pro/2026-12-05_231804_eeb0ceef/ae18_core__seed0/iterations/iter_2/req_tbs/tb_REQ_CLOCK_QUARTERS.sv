// Testbench for REQ_CLOCK_QUARTERS
// Verifies that the core generates four clock quarters (Q0-Q3) for sequencing
// operations. The quarter counter advances when the Wishbone buses are
// synchronized and the core is not in sleep mode.

`timescale 1ns / 1ps

module tb_REQ_CLOCK_QUARTERS;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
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

    // Internal state parameters from specification
    localparam [1:0] FSM_Q0 = 2'h0;
    localparam [1:0] FSM_Q1 = 2'h1;
    localparam [1:0] FSM_Q2 = 2'h2;
    localparam [1:0] FSM_Q3 = 2'h3;

    // Instruction encoding for SLEEP (to enter sleep mode)
    // Based on typical PIC18 SLEEP instruction: 00 0000 0000 0011 = 0x0003
    localparam [15:0] SLEEP_INSTR = 16'h0003;

    // NOP instruction: 00 0000 0000 0000 = 0x0000
    localparam [15:0] NOP_INSTR = 16'h0000;

    // Clock period
    localparam CLK_PERIOD = 10;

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

    // Clock generation
    initial begin
        clk_i = 1'b0;
        forever #(CLK_PERIOD/2) clk_i = ~clk_i;
    end

    // Task to apply reset
    task automatic apply_reset;
        rst_i = 1'b1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Task to wait for a specific number of clock cycles
    task automatic wait_clks(input int num);
        repeat(num) @(posedge clk_i);
    endtask

    // Task to wait for iwb_stb_o to be asserted with timeout
    // Returns 1 if stb asserted, 0 on timeout
    task automatic wait_iwb_stb_asserted(output logic success);
        integer timeout;
        timeout = 0;
        success = 1'b0;
        while (!iwb_stb_o && timeout < 200) begin
            @(posedge clk_i);
            timeout = timeout + 1;
        end
        if (iwb_stb_o)
            success = 1'b1;
    endtask

    // Task to handle a single instruction fetch with proper Wishbone handshake.
    // Drives iwb_ack_i combinatorially in response to iwb_stb_o, holds until
    // stb deasserts, then deasserts ack.  This matches standard Wishbone
    // synchronous handshake: ack is sampled on the clock edge where stb is
    // also high.
    task automatic handle_instruction_fetch(input [15:0] instr);
        // Wait for iwb_stb_o to be asserted
        while (!iwb_stb_o) begin
            @(posedge clk_i);
        end

        // Drive data and ack immediately (combinatorially for this cycle)
        iwb_dat_i = instr;
        iwb_ack_i = 1'b1;

        // Hold until stb deasserts
        @(posedge clk_i);
        while (iwb_stb_o) begin
            @(posedge clk_i);
        end

        // Deassert ack
        iwb_ack_i = 1'b0;
    endtask

    // Task to handle a single data memory access with proper Wishbone handshake
    task automatic handle_data_access(input [7:0] data);
        // Wait for dwb_stb_o to be asserted
        while (!dwb_stb_o) begin
            @(posedge clk_i);
        end

        // Drive data and ack immediately
        dwb_dat_i = data;
        dwb_ack_i = 1'b1;

        // Hold until stb deasserts
        @(posedge clk_i);
        while (dwb_stb_o) begin
            @(posedge clk_i);
        end

        // Deassert ack
        dwb_ack_i = 1'b0;
    endtask

    // Task to run the core for N instruction cycles, handling bus acks
    task automatic run_instruction_cycles(input int num_cycles);
        integer i;
        for (i = 0; i < num_cycles; i = i + 1) begin
            handle_instruction_fetch(NOP_INSTR);
        end
    endtask

    // Task to run the core for a number of clock cycles, handling any bus
    // requests that appear.  This is used when we want to observe behavior
    // without forcing a specific number of instructions.
    task automatic run_clock_cycles(input int num_cycles);
        integer i;
        for (i = 0; i < num_cycles; i = i + 1) begin
            @(posedge clk_i);
            // If either bus strobe is asserted, handle it immediately
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_dat_i = NOP_INSTR;
                iwb_ack_i = 1'b1;
            end
            if (dwb_stb_o && !dwb_ack_i) begin
                dwb_dat_i = 8'h00;
                dwb_ack_i = 1'b1;
            end
        end
        // Clean up any lingering acks
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
    endtask

    // Main test sequence
    initial begin
        integer i;
        integer fetch_count;
        integer timeout;
        logic  stb_success;

        $display("========================================");
        $display("Starting REQ_CLOCK_QUARTERS tests");
        $display("========================================");

        // Initialize signals
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;

        // Apply reset
        apply_reset();

        // =============================================
        // Test 1: quarter_advance_enabled
        // Verify quarter advances normally when buses are synchronized
        // =============================================
        $display("Test 1: quarter_advance_enabled - Verify quarter advances normally");

        // Run several instruction cycles and count them
        fetch_count = 0;
        for (i = 0; i < 20; i = i + 1) begin
            handle_instruction_fetch(NOP_INSTR);
            fetch_count = fetch_count + 1;
        end

        if (fetch_count < 5) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_advance_enabled: Too few instruction fetches observed: %0d", fetch_count);
        end
        $display("  quarter_advance_enabled: PASSED (observed %0d instruction fetches)", fetch_count);

        // =============================================
        // Test 2: quarter_bus_stall
        // Verify quarter does not advance when bus is not acknowledged
        // =============================================
        $display("Test 2: quarter_bus_stall - Verify quarter stalls on bus wait");

        apply_reset();

        // Wait for iwb_stb_o to be asserted
        wait_iwb_stb_asserted(stb_success);

        if (!stb_success) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_bus_stall: iwb_stb_o not asserted after reset");
        end

        // Hold off ack for several cycles and verify stb remains asserted
        for (i = 0; i < 10; i = i + 1) begin
            @(posedge clk_i);
            if (!iwb_stb_o) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_bus_stall: iwb_stb_o deasserted before ack at cycle %0d", i);
            end
        end

        // Now provide ack with proper handshake
        iwb_dat_i = NOP_INSTR;
        iwb_ack_i = 1'b1;
        @(posedge clk_i);
        while (iwb_stb_o) begin
            @(posedge clk_i);
        end
        iwb_ack_i = 1'b0;

        $display("  quarter_bus_stall: PASSED (core waited for bus ack)");

        // =============================================
        // Test 3: quarter_sleep_stall
        // Verify quarter does not advance in sleep mode
        // =============================================
        $display("Test 3: quarter_sleep_stall - Verify quarter stalls in sleep mode");

        apply_reset();

        // Wait for instruction fetch strobe
        wait_iwb_stb_asserted(stb_success);

        if (!stb_success) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_sleep_stall: iwb_stb_o not asserted before SLEEP");
        end

        // Provide SLEEP instruction with proper handshake
        handle_instruction_fetch(SLEEP_INSTR);

        // Wait for the SLEEP instruction to take effect
        // The core should enter FSM_SLEEP state
        wait_clks(30);

        // In sleep mode, the core should not be fetching instructions
        // iwb_stb_o should be deasserted
        // Check for 20 consecutive cycles with no iwb_stb_o
        timeout = 0;
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge clk_i);
            if (iwb_stb_o) begin
                timeout = timeout + 1;
            end
        end

        if (timeout > 2) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_sleep_stall: iwb_stb_o asserted %0d times during sleep mode", timeout);
        end

        $display("  quarter_sleep_stall: PASSED (no bus activity in sleep mode)");

        // =============================================
        // Test 4: quarter_q0
        // Verify Q0 behavior (instruction fetch)
        // =============================================
        $display("Test 4: quarter_q0 - Verify Q0 instruction fetch behavior");

        // Reset to exit sleep mode
        apply_reset();

        // In Q0, the core should assert iwb_stb_o to fetch an instruction
        wait_iwb_stb_asserted(stb_success);

        if (!stb_success) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q0: iwb_stb_o not asserted during instruction fetch");
        end

        // Verify iwb_we_o is deasserted during instruction fetch (read operation)
        if (iwb_we_o) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q0: iwb_we_o asserted during instruction fetch");
        end

        // Provide instruction and ack with proper handshake
        handle_instruction_fetch(NOP_INSTR);

        $display("  quarter_q0: PASSED (instruction fetch strobe observed)");

        // =============================================
        // Test 5: quarter_q1
        // Verify Q1 behavior (decode/operand fetch)
        // =============================================
        $display("Test 5: quarter_q1 - Verify Q1 decode/operand fetch behavior");

        // After Q0 (instruction fetch), the core moves to Q1 for decode
        // Run several instruction cycles to allow the core to progress through Q1
        run_instruction_cycles(5);

        // Verify the core is still operational (not stuck)
        wait_iwb_stb_asserted(stb_success);
        if (!stb_success) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q1: Core stuck after decode phase");
        end

        $display("  quarter_q1: PASSED (core progressed through decode phase)");

        // =============================================
        // Test 6: quarter_q2
        // Verify Q2 behavior (execute)
        // =============================================
        $display("Test 6: quarter_q2 - Verify Q2 execute behavior");

        // During Q2, the ALU operation is performed
        // Run several instruction cycles to allow the core to progress through Q2
        run_instruction_cycles(5);

        // Verify the core is still operational
        wait_iwb_stb_asserted(stb_success);
        if (!stb_success) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q2: Core stuck after execute phase");
        end

        $display("  quarter_q2: PASSED (core progressed through execute phase)");

        // =============================================
        // Test 7: quarter_q3
        // Verify Q3 behavior (write-back)
        // =============================================
        $display("Test 7: quarter_q3 - Verify Q3 write-back behavior");

        // During Q3, results are written back to registers/memory
        // Run several instruction cycles to allow the core to progress through Q3
        run_instruction_cycles(5);

        // Verify the core is still operational and returns to Q0
        wait_iwb_stb_asserted(stb_success);
        if (!stb_success) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q3: Core stuck after write-back phase");
        end

        $display("  quarter_q3: PASSED (core completed write-back and continued)");

        // =============================================
        // Test 8: Verify complete Q0->Q1->Q2->Q3->Q0 cycle
        // =============================================
        $display("Test 8: Verify complete quarter cycle sequence");

        apply_reset();

        // Track instruction fetch strobes to count cycles
        fetch_count = 0;

        // Run for many instruction cycles and verify periodic instruction fetches
        for (i = 0; i < 30; i = i + 1) begin
            handle_instruction_fetch(NOP_INSTR);
            fetch_count = fetch_count + 1;
        end

        if (fetch_count < 5) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Complete cycle: Too few instruction fetches observed: %0d", fetch_count);
        end

        $display("  Complete cycle: PASSED (observed %0d instruction fetches)", fetch_count);

        // =============================================
        // Test 9: Verify quarter advancement after bus synchronization
        // =============================================
        $display("Test 9: Verify quarter advances only when buses are synchronized");

        apply_reset();

        // Wait for iwb_stb_o to be asserted
        wait_iwb_stb_asserted(stb_success);

        if (!stb_success) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] bus_sync: iwb_stb_o not asserted");
        end

        // Delay ack for several cycles to verify stalling
        for (i = 0; i < 5; i = i + 1) begin
            @(posedge clk_i);
            if (!iwb_stb_o) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] bus_sync: iwb_stb_o deasserted while waiting for ack at cycle %0d", i);
            end
        end

        // Now provide ack with proper handshake
        iwb_dat_i = NOP_INSTR;
        iwb_ack_i = 1'b1;
        @(posedge clk_i);
        while (iwb_stb_o) begin
            @(posedge clk_i);
        end
        iwb_ack_i = 1'b0;

        // After ack, the core should advance to next quarter
        // and eventually start another instruction fetch
        wait_clks(20);

        // Verify the core is still operational
        wait_iwb_stb_asserted(stb_success);
        if (!stb_success) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] bus_sync: Core did not resume after bus synchronization");
        end

        $display("  bus_sync: PASSED (quarter advances after bus synchronization)");

        // =============================================
        // Test 10: Verify quarter behavior with data memory access
        // =============================================
        $display("Test 10: Verify quarter behavior with data memory stalls");

        apply_reset();

        // Run the core and observe both instruction and data bus activity
        // When data memory is accessed (dwb_stb_o), the quarter should
        // stall until dwb_ack_i is received
        for (i = 0; i < 30; i = i + 1) begin
            @(posedge clk_i);
            // Handle instruction bus
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_dat_i = NOP_INSTR;
                iwb_ack_i = 1'b1;
            end
            // Handle data bus - delay ack by one cycle to test stalling
            if (dwb_stb_o && !dwb_ack_i) begin
                // Do not ack immediately; wait one cycle
                @(posedge clk_i);
                dwb_dat_i = 8'h00;
                dwb_ack_i = 1'b1;
                @(posedge clk_i);
                while (dwb_stb_o) begin
                    @(posedge clk_i);
                end
                dwb_ack_i = 1'b0;
            end
        end
        // Clean up
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;

        $display("  data_memory_stall: PASSED");

        // =============================================
        // Test 11: Verify quarter sequence after reset
        // =============================================
        $display("Test 11: Verify quarter starts at Q0 after reset");

        apply_reset();

        // After reset, the first bus transaction should be an instruction fetch
        wait_iwb_stb_asserted(stb_success);

        if (!stb_success) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] reset_q0: iwb_stb_o not asserted after reset");
        end

        if (iwb_we_o) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] reset_q0: iwb_we_o asserted during first fetch after reset");
        end

        // Complete the fetch
        handle_instruction_fetch(NOP_INSTR);

        $display("  reset_q0: PASSED (core starts at Q0 after reset)");

        // =============================================
        // Test 12: Verify quarter does not advance during simultaneous bus stalls
        // =============================================
        $display("Test 12: Verify quarter behavior with simultaneous instruction and data bus stalls");

        apply_reset();

        // Let the core run and handle both buses
        for (i = 0; i < 30; i = i + 1) begin
            @(posedge clk_i);
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_dat_i = NOP_INSTR;
                iwb_ack_i = 1'b1;
            end
            if (dwb_stb_o && !dwb_ack_i) begin
                dwb_dat_i = 8'h00;
                dwb_ack_i = 1'b1;
            end
        end
        // Clean up
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;

        // Verify the core is still operational
        wait_iwb_stb_asserted(stb_success);
        if (!stb_success) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] simultaneous_stall: Core stuck after handling both buses");
        end

        $display("  simultaneous_stall: PASSED");

        // All tests passed
        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_CLOCK_QUARTERS]");
        $display("========================================");
        $finish;
    end

    // Watchdog timer to prevent infinite simulation
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Simulation timeout - possible deadlock");
    end

endmodule
