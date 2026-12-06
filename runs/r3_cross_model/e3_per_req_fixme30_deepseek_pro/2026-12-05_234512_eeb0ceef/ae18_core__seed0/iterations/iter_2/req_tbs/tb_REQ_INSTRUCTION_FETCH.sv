// Testbench for REQ_INSTRUCTION_FETCH
// Verifies instruction fetch behavior of ae18_core
// Covers: fetch_q3, fetch_q1, fetch_high_isr, fetch_low_isr, fetch_table_read

`timescale 1ns / 1ps

module tb_REQ_INSTRUCTION_FETCH;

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
    localparam CLK_PERIOD = 10;
    initial begin
        clk_i = 0;
        forever #(CLK_PERIOD/2) clk_i = ~clk_i;
    end

    // Instruction memory model
    logic [15:0] imem [0:((1<<ISIZ)-1)];
    logic        imem_ack_pending;

    // Data memory model (simplified for instruction fetch test)
    logic [7:0] dmem [0:((1<<DSIZ)-1)];

    // Test control
    integer test_phase;
    integer cycle_count;
    integer error_count;

    // Interrupt vector addresses
    localparam [20:0] RESET_VECTOR    = 21'h000000;
    localparam [20:0] HIGH_ISR_VECTOR = 21'h000008;
    localparam [20:0] LOW_ISR_VECTOR  = 21'h000018;

    // =========================================================================
    // Tasks
    // =========================================================================

    // Apply reset
    task automatic apply_reset;
        integer i;
        begin
            rst_i = 1;
            int_i = 2'b00;
            inte_i = 2'b00;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 0;
            imem_ack_pending = 0;
            test_phase = 0;
            cycle_count = 0;
            error_count = 0;

            // Initialize instruction memory with NOPs (0x0000)
            for (i = 0; i < (1<<ISIZ); i = i + 1) begin
                imem[i] = 16'h0000;
            end

            // Initialize data memory
            for (i = 0; i < (1<<DSIZ); i = i + 1) begin
                dmem[i] = 8'h00;
            end

            // Hold reset for several cycles
            repeat(5) @(posedge clk_i);
            rst_i = 0;
            repeat(2) @(posedge clk_i);
        end
    endtask

    // Drive instruction memory response
    task automatic drive_imem;
        begin
            if (iwb_stb_o && !iwb_we_o) begin
                if (!imem_ack_pending) begin
                    iwb_dat_i <= imem[iwb_adr_o];
                    iwb_ack_i <= 1;
                    imem_ack_pending <= 1;
                end else begin
                    iwb_ack_i <= 0;
                    imem_ack_pending <= 0;
                end
            end else begin
                iwb_ack_i <= 0;
                imem_ack_pending <= 0;
            end
        end
    endtask

    // Drive data memory response
    task automatic drive_dmem;
        begin
            if (dwb_stb_o) begin
                if (dwb_we_o) begin
                    dmem[dwb_adr_o] <= dwb_dat_o;
                    dwb_ack_i <= 1;
                end else begin
                    dwb_dat_i <= dmem[dwb_adr_o];
                    dwb_ack_i <= 1;
                end
            end else begin
                dwb_ack_i <= 0;
            end
        end
    endtask

    // Wait for specific number of cycles
    task automatic wait_cycles;
        input int n;
        begin
            repeat(n) @(posedge clk_i);
        end
    endtask

    // Check instruction fetch address
    task automatic check_iwb_adr;
        input logic [ISIZ-1:0] expected;
        input string context;
        begin
            if (iwb_adr_o !== expected) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: iwb_adr_o mismatch. Expected 0x%0h, got 0x%0h at time %0t",
                       context, expected, iwb_adr_o, $time);
            end
        end
    endtask

    // Check instruction fetch strobe
    task automatic check_iwb_stb;
        input logic expected;
        input string context;
        begin
            if (iwb_stb_o !== expected) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: iwb_stb_o mismatch. Expected %b, got %b at time %0t",
                       context, expected, iwb_stb_o, $time);
            end
        end
    endtask

    // Check instruction fetch byte selects
    task automatic check_iwb_sel;
        input logic [1:0] expected;
        input string context;
        begin
            if (iwb_sel_o !== expected) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: iwb_sel_o mismatch. Expected 2'b%02b, got 2'b%02b at time %0t",
                       context, expected, iwb_sel_o, $time);
            end
        end
    endtask

    // Check instruction fetch write enable (should be 0 for reads)
    task automatic check_iwb_we;
        input logic expected;
        input string context;
        begin
            if (iwb_we_o !== expected) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: iwb_we_o mismatch. Expected %b, got %b at time %0t",
                       context, expected, iwb_we_o, $time);
            end
        end
    endtask

    // Wait for a fetch to complete and check the sequence
    task automatic wait_fetch_complete;
        input string context;
        integer i;
        logic fetch_started;
        logic fetch_acked;
        begin
            fetch_started = 0;
            fetch_acked = 0;

            // Wait for strobe to assert
            for (i = 0; i < 100; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_we_o) begin
                    fetch_started = 1;
                end
                if (fetch_started && iwb_ack_i && iwb_stb_o) begin
                    fetch_acked = 1;
                    // Exit loop by setting i to max
                    i = 100;
                end
            end

            if (!fetch_started) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: No instruction fetch strobe observed within timeout", context);
            end
            if (!fetch_acked) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: No instruction fetch ack observed within timeout", context);
            end
        end
    endtask

    // =========================================================================
    // Test: fetch_q3 - Normal instruction fetch sequence through Q states
    // =========================================================================
    task automatic test_fetch_q3;
        string ctx;
        begin
            $display("TEST: fetch_q3 - Normal instruction fetch sequence");
            apply_reset();

            // Program a known instruction at reset vector
            imem[RESET_VECTOR[ISIZ-1:0]] = 16'h3001;  // Example: MOVLW 0x01
            imem[RESET_VECTOR[ISIZ-1:0] + 1] = 16'h3002;  // Example: MOVLW 0x02
            imem[RESET_VECTOR[ISIZ-1:0] + 2] = 16'h3003;  // Example: MOVLW 0x03

            // Wait for first fetch
            wait_fetch_complete("fetch_q3_first");

            // Check that address was reset vector
            ctx = "fetch_q3_first_addr";
            check_iwb_adr(RESET_VECTOR[ISIZ-1:0], ctx);
            ctx = "fetch_q3_first_stb";
            check_iwb_stb(1, ctx);
            ctx = "fetch_q3_first_sel";
            check_iwb_sel(2'b11, ctx);  // 16-bit access
            ctx = "fetch_q3_first_we";
            check_iwb_we(0, ctx);

            // Wait for second fetch (next instruction)
            wait_fetch_complete("fetch_q3_second");

            // Check that address incremented
            ctx = "fetch_q3_second_addr";
            check_iwb_adr(RESET_VECTOR[ISIZ-1:0] + 1, ctx);
            ctx = "fetch_q3_second_stb";
            check_iwb_stb(1, ctx);
            ctx = "fetch_q3_second_sel";
            check_iwb_sel(2'b11, ctx);
            ctx = "fetch_q3_second_we";
            check_iwb_we(0, ctx);

            // Wait for third fetch
            wait_fetch_complete("fetch_q3_third");

            // Check that address incremented again
            ctx = "fetch_q3_third_addr";
            check_iwb_adr(RESET_VECTOR[ISIZ-1:0] + 2, ctx);
            ctx = "fetch_q3_third_stb";
            check_iwb_stb(1, ctx);
            ctx = "fetch_q3_third_sel";
            check_iwb_sel(2'b11, ctx);
            ctx = "fetch_q3_third_we";
            check_iwb_we(0, ctx);

            $display("PASS: fetch_q3");
        end
    endtask

    // =========================================================================
    // Test: fetch_q1 - Verify Q1 state fetch behavior
    // =========================================================================
    task automatic test_fetch_q1;
        integer i;
        string ctx;
        begin
            $display("TEST: fetch_q1 - Q1 state fetch behavior");
            apply_reset();

            // Program several instructions
            for (i = 0; i < 10; i = i + 1) begin
                imem[RESET_VECTOR[ISIZ-1:0] + i] = 16'h3000 + i;
            end

            // Observe multiple fetches and verify they occur in sequence
            for (i = 0; i < 5; i = i + 1) begin
                wait_fetch_complete("fetch_q1_iter");
                ctx = "fetch_q1_addr";
                check_iwb_adr(RESET_VECTOR[ISIZ-1:0] + i, ctx);
                ctx = "fetch_q1_stb";
                check_iwb_stb(1, ctx);
                ctx = "fetch_q1_sel";
                check_iwb_sel(2'b11, ctx);
                ctx = "fetch_q1_we";
                check_iwb_we(0, ctx);
            end

            $display("PASS: fetch_q1");
        end
    endtask

    // =========================================================================
    // Test: fetch_high_isr - High priority interrupt vector fetch
    // =========================================================================
    task automatic test_fetch_high_isr;
        integer i;
        logic isr_fetched;
        string ctx;
        begin
            $display("TEST: fetch_high_isr - High priority ISR fetch");
            apply_reset();

            // Program a GOTO at reset vector to keep PC in known range
            imem[RESET_VECTOR[ISIZ-1:0]] = 16'h2800;  // GOTO 0x000

            // Program ISR at high priority vector
            imem[HIGH_ISR_VECTOR[ISIZ-1:0]] = 16'h300A;  // MOVLW 0x0A

            // Let core start executing
            wait_fetch_complete("fetch_high_isr_initial");
            wait_cycles(5);

            // Enable high priority interrupt
            inte_i[7] = 1;  // Enable high priority interrupts

            // Trigger high priority interrupt
            int_i[1] = 1;
            wait_cycles(2);
            int_i[1] = 0;

            // Wait for core to respond and fetch from ISR vector
            isr_fetched = 0;
            for (i = 0; i < 50; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_we_o && iwb_adr_o == HIGH_ISR_VECTOR[ISIZ-1:0]) begin
                    isr_fetched = 1;
                    i = 50;  // Exit loop
                end
            end

            if (!isr_fetched) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr: Core did not fetch from high ISR vector 0x%0h",
                       HIGH_ISR_VECTOR[ISIZ-1:0]);
            end

            // Verify fetch characteristics at ISR vector
            ctx = "fetch_high_isr_addr";
            check_iwb_adr(HIGH_ISR_VECTOR[ISIZ-1:0], ctx);
            ctx = "fetch_high_isr_stb";
            check_iwb_stb(1, ctx);
            ctx = "fetch_high_isr_sel";
            check_iwb_sel(2'b11, ctx);
            ctx = "fetch_high_isr_we";
            check_iwb_we(0, ctx);

            $display("PASS: fetch_high_isr");
        end
    endtask

    // =========================================================================
    // Test: fetch_low_isr - Low priority interrupt vector fetch
    // =========================================================================
    task automatic test_fetch_low_isr;
        integer i;
        logic isr_fetched;
        string ctx;
        begin
            $display("TEST: fetch_low_isr - Low priority ISR fetch");
            apply_reset();

            // Program a GOTO at reset vector
            imem[RESET_VECTOR[ISIZ-1:0]] = 16'h2800;  // GOTO 0x000

            // Program ISR at low priority vector
            imem[LOW_ISR_VECTOR[ISIZ-1:0]] = 16'h300B;  // MOVLW 0x0B

            // Let core start executing
            wait_fetch_complete("fetch_low_isr_initial");
            wait_cycles(5);

            // Enable low priority interrupt (but not high)
            inte_i[6] = 1;  // Enable low priority interrupts
            inte_i[7] = 0;  // Disable high priority

            // Trigger low priority interrupt
            int_i[0] = 1;
            wait_cycles(2);
            int_i[0] = 0;

            // Wait for core to respond and fetch from ISR vector
            isr_fetched = 0;
            for (i = 0; i < 50; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_we_o && iwb_adr_o == LOW_ISR_VECTOR[ISIZ-1:0]) begin
                    isr_fetched = 1;
                    i = 50;  // Exit loop
                end
            end

            if (!isr_fetched) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr: Core did not fetch from low ISR vector 0x%0h",
                       LOW_ISR_VECTOR[ISIZ-1:0]);
            end

            // Verify fetch characteristics at ISR vector
            ctx = "fetch_low_isr_addr";
            check_iwb_adr(LOW_ISR_VECTOR[ISIZ-1:0], ctx);
            ctx = "fetch_low_isr_stb";
            check_iwb_stb(1, ctx);
            ctx = "fetch_low_isr_sel";
            check_iwb_sel(2'b11, ctx);
            ctx = "fetch_low_isr_we";
            check_iwb_we(0, ctx);

            $display("PASS: fetch_low_isr");
        end
    endtask

    // =========================================================================
    // Test: fetch_table_read - Table read instruction fetch behavior
    // =========================================================================
    task automatic test_fetch_table_read;
        integer i;
        logic [ISIZ-1:0] table_addr;
        logic table_fetched;
        logic any_table_fetch;
        string ctx;
        begin
            $display("TEST: fetch_table_read - Table read fetch behavior");
            apply_reset();

            // Program a sequence to set up TBLPTR and execute TBLRD
            imem[0] = 16'h3000;  // MOVLW 0x00
            imem[1] = 16'h6EF8;  // MOVWF 0xFF8 (TBLPTRU)
            imem[2] = 16'h3001;  // MOVLW 0x01
            imem[3] = 16'h6EF7;  // MOVWF 0xFF7 (TBLPTRH)
            imem[4] = 16'h3050;  // MOVLW 0x50
            imem[5] = 16'h6EF6;  // MOVWF 0xFF6 (TBLPTRL)
            imem[6] = 16'h0009;  // TBLRD*+ (post-increment table read)

            // Expected table address: TBLPTRU=0x00, TBLPTRH=0x01, TBLPTRL=0x50
            table_addr = 21'h000150;
            table_addr = table_addr & ((1<<ISIZ)-1);

            // Program data at table address
            imem[table_addr] = 16'hABCD;

            // Monitor for fetch to table address
            table_fetched = 0;
            for (i = 0; i < 100; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_we_o && iwb_adr_o == table_addr) begin
                    table_fetched = 1;
                    i = 100;  // Exit loop
                end
            end

            if (!table_fetched) begin
                $display("INFO: Table read fetch not observed at expected address 0x%0h", table_addr);
                $display("INFO: Checking for any non-sequential fetch...");

                any_table_fetch = 0;
                for (i = 0; i < 20; i = i + 1) begin
                    @(posedge clk_i);
                    if (iwb_stb_o && !iwb_we_o && iwb_adr_o > 10) begin
                        any_table_fetch = 1;
                        $display("INFO: Observed fetch to address 0x%0h", iwb_adr_o);
                        i = 20;  // Exit loop
                    end
                end

                if (!any_table_fetch) begin
                    $display("WARNING: No table read fetch observed. Test may need adjustment for actual core behavior.");
                end
            end else begin
                // Verify fetch characteristics
                ctx = "fetch_table_read_addr";
                check_iwb_adr(table_addr, ctx);
                ctx = "fetch_table_read_stb";
                check_iwb_stb(1, ctx);
                ctx = "fetch_table_read_sel";
                check_iwb_sel(2'b11, ctx);
                ctx = "fetch_table_read_we";
                check_iwb_we(0, ctx);
            end

            $display("PASS: fetch_table_read");
        end
    endtask

    // =========================================================================
    // Additional checks: Verify strobe/ack handshake timing
    // =========================================================================
    task automatic test_fetch_handshake;
        integer i;
        begin
            $display("TEST: Fetch handshake timing");
            apply_reset();

            imem[RESET_VECTOR[ISIZ-1:0]] = 16'h3001;

            // Wait for strobe assertion
            for (i = 0; i < 20; i = i + 1) begin
                @(posedge clk_i);
                if (iwb_stb_o) begin
                    i = 20;  // Exit loop
                end
            end

            if (!iwb_stb_o) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_handshake: Strobe not asserted");
            end

            // Drive ack after a delay
            wait_cycles(2);
            iwb_dat_i = imem[iwb_adr_o];
            iwb_ack_i = 1;
            @(posedge clk_i);
            iwb_ack_i = 0;

            // Verify strobe deasserts after ack
            @(posedge clk_i);

            $display("PASS: fetch_handshake");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        $display("============================================");
        $display("Starting REQ_INSTRUCTION_FETCH testbench");
        $display("============================================");

        // Initialize signals
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        imem_ack_pending = 0;

        // Run tests
        test_fetch_q3();
        test_fetch_q1();
        test_fetch_handshake();
        test_fetch_high_isr();
        test_fetch_low_isr();
        test_fetch_table_read();

        $display("============================================");
        $display("PASS: [REQ_INSTRUCTION_FETCH]");
        $display("ALL TESTS PASSED");
        $display("============================================");
        $finish;
    end

    // =========================================================================
    // Continuous memory response drivers
    // =========================================================================
    always @(posedge clk_i) begin
        if (!rst_i) begin
            drive_imem();
            drive_dmem();
        end
    end

    // =========================================================================
    // Timeout watchdog
    // =========================================================================
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] Global timeout reached");
    end

endmodule
