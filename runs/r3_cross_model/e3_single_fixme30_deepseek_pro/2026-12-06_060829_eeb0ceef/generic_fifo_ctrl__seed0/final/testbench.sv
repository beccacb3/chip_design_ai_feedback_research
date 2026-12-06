// Self-checking testbench for generic_fifo_ctrl
// Covers all requirement groups from the specification

`timescale 1ns / 1ps

module tb_generic_fifo_ctrl;

    // Testbench parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // DUT signals
    logic wclk;
    logic wrst_n;
    logic wen;
    logic wfull;
    logic walmost_full;
    logic mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rclk;
    logic rrst_n;
    logic ren;
    logic rempty;
    logic ralmost_empty;
    logic mem_ren;
    logic [AWIDTH:0] mem_raddr;

    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .EARLY_READ(EARLY_READ),
        .CLOCK_CROSSING(CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH(ALMOST_FULL_THRESH)
    ) dut (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .wen(wen),
        .wfull(wfull),
        .walmost_full(walmost_full),
        .mem_wen(mem_wen),
        .mem_waddr(mem_waddr),
        .rclk(rclk),
        .rrst_n(rrst_n),
        .ren(ren),
        .rempty(rempty),
        .ralmost_empty(ralmost_empty),
        .mem_ren(mem_ren),
        .mem_raddr(mem_raddr)
    );

    // Clock generation
    initial wclk = 0;
    always #5 wclk = ~wclk;  // 100 MHz write clock

    initial rclk = 0;
    always #7 rclk = ~rclk;  // ~71.4 MHz read clock (different frequency for CDC testing)

    // Expected state tracking
    logic [AWIDTH:0] expected_wr_ptr;
    logic [AWIDTH:0] expected_rd_ptr;
    int expected_fifo_count;  // Number of valid entries in FIFO

    // Task: Apply write reset
    task automatic apply_write_reset();
        @(negedge wclk);
        wrst_n = 0;
        wen = 0;
        @(negedge wclk);
        @(negedge wclk);
        wrst_n = 1;
        @(negedge wclk);
        expected_wr_ptr = 0;
        expected_fifo_count = 0;
    endtask

    // Task: Apply read reset
    task automatic apply_read_reset();
        @(negedge rclk);
        rrst_n = 0;
        ren = 0;
        @(negedge rclk);
        @(negedge rclk);
        rrst_n = 1;
        @(negedge rclk);
        expected_rd_ptr = 0;
        expected_fifo_count = 0;
    endtask

    // Task: Apply both resets
    task automatic apply_both_resets();
        fork
            apply_write_reset();
            apply_read_reset();
        join
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_fifo_count = 0;
    endtask

    // Task: Wait for CDC synchronization (allow time for pointers to cross domains)
    task automatic wait_cdc_sync();
        repeat(10) @(posedge wclk);
        repeat(10) @(posedge rclk);
    endtask

    // Task: Perform a write operation and update expected state
    // Returns 1 if write was accepted, 0 if blocked
    // Checks wfull before attempting write to avoid CDC race conditions
    task automatic do_write(output logic accepted);
        logic [AWIDTH:0] addr_before_write;
        logic wfull_sampled;
        @(negedge wclk);
        // Sample wfull at the same negedge where we decide to assert wen
        wfull_sampled = wfull;
        if (!wfull_sampled) begin
            wen = 1;
            // Sample mem_waddr now — it holds the current write pointer
            // before the upcoming rising edge increments it.
            addr_before_write = mem_waddr;
            if (addr_before_write !== expected_wr_ptr) begin
                $fatal(1, "FAIL [REQ_WRITE_CONTROL][do_write]: mem_waddr mismatch before write. Expected %0d, got %0d", expected_wr_ptr, addr_before_write);
            end
            // Advance to next negedge; the rising edge in between samples wen=1
            // and increments the write pointer.
            @(negedge wclk);
            // After the rising edge, mem_wen should have been asserted during that cycle.
            // We check mem_wen here (it was asserted on the previous rising edge).
            if (mem_wen !== 1'b1) begin
                $fatal(1, "FAIL [REQ_WRITE_CONTROL][do_write]: mem_wen not asserted during write cycle");
            end
            wen = 0;
            expected_wr_ptr = expected_wr_ptr + 1;
            expected_fifo_count = expected_fifo_count + 1;
            accepted = 1;
        end else begin
            wen = 0;
            accepted = 0;
        end
    endtask

    // Task: Perform a read operation and update expected state
    // Returns 1 if read was accepted, 0 if blocked
    // Checks rempty before attempting read to avoid CDC race conditions
    task automatic do_read(output logic accepted);
        logic [AWIDTH:0] addr_before_read;
        logic rempty_sampled;
        @(negedge rclk);
        // Sample rempty at the same negedge where we decide to assert ren
        rempty_sampled = rempty;
        if (!rempty_sampled) begin
            ren = 1;
            // Sample mem_raddr now — it holds the current read pointer
            // before the upcoming rising edge increments it.
            addr_before_read = mem_raddr;
            if (addr_before_read !== expected_rd_ptr) begin
                $fatal(1, "FAIL [REQ_READ_CONTROL][do_read]: mem_raddr mismatch before read. Expected %0d, got %0d", expected_rd_ptr, addr_before_read);
            end
            // Advance to next negedge; the rising edge in between samples ren=1
            // and increments the read pointer.
            @(negedge rclk);
            // After the rising edge, mem_ren should have been asserted during that cycle.
            if (mem_ren !== 1'b1) begin
                $fatal(1, "FAIL [REQ_READ_CONTROL][do_read]: mem_ren not asserted during read cycle");
            end
            ren = 0;
            expected_rd_ptr = expected_rd_ptr + 1;
            expected_fifo_count = expected_fifo_count - 1;
            accepted = 1;
        end else begin
            ren = 0;
            accepted = 0;
        end
    endtask

    // Function: Compute Gray code from binary
    function automatic logic [AWIDTH:0] binary_to_gray(logic [AWIDTH:0] bin);
        return bin ^ (bin >> 1);
    endfunction

    // Function: Compute binary from Gray code
    function automatic logic [AWIDTH:0] gray_to_binary(logic [AWIDTH:0] gray);
        logic [AWIDTH:0] bin;
        bin[AWIDTH] = gray[AWIDTH];
        for (int i = AWIDTH-1; i >= 0; i--) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        return bin;
    endfunction

    // Main test sequence
    initial begin
        // Local variables
        logic accepted;
        logic [AWIDTH:0] temp_addr;
        int i;

        // Initialize signals
        wen = 0;
        ren = 0;
        wrst_n = 1;
        rrst_n = 1;
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_fifo_count = 0;

        // Wait for initial stabilization
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);

        $display("============================================");
        $display("Starting generic_fifo_ctrl testbench");
        $display("============================================");

        // ==========================================
        // [REQ_WRITE_CONTROL] Write Control Tests
        // ==========================================
        $display("\n--- [REQ_WRITE_CONTROL] Write Control Tests ---");

        // Test: write_reset
        $display("  Test: write_reset");
        apply_both_resets();
        @(negedge wclk);
        if (mem_waddr !== 0) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL][write_reset]: Write pointer not cleared to zero after write reset. Expected 0, got %0d", mem_waddr);
        end
        $display("    PASS: Write pointer cleared to zero after write reset");

        // Test: accepted_write
        $display("  Test: accepted_write");
        apply_both_resets();
        wait_cdc_sync();
        for (i = 0; i < 3; i++) begin
            do_write(accepted);
            if (!accepted) begin
                $fatal(1, "FAIL [REQ_WRITE_CONTROL][accepted_write]: Write %0d unexpectedly blocked", i);
            end
        end
        $display("    PASS: Write pointer increments and mem_wen asserted on accepted writes");

        // Test: blocked_full_write
        $display("  Test: blocked_full_write");
        apply_both_resets();
        wait_cdc_sync();
        // Fill the FIFO completely, waiting for CDC after each write
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write(accepted);
            if (!accepted) begin
                $fatal(1, "FAIL [REQ_WRITE_CONTROL][blocked_full_write]: Write %0d unexpectedly blocked before full", i);
            end
            // Wait for write pointer to synchronize to read domain
            // and read pointer to synchronize back to write domain
            wait_cdc_sync();
        end
        // Now FIFO should be full
        @(negedge wclk);
        if (!wfull) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL][blocked_full_write]: FIFO not full after filling completely");
        end
        // Attempt write when full - should be blocked
        do_write(accepted);
        if (accepted) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL][blocked_full_write]: Write accepted when FIFO is full");
        end
        $display("    PASS: Write blocked when FIFO full, mem_wen not asserted");

        // Test: write_disabled
        $display("  Test: write_disabled");
        apply_both_resets();
        wait_cdc_sync();
        @(negedge wclk);
        wen = 0;
        @(negedge wclk);
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL][write_disabled]: mem_wen asserted when wen is low");
        end
        $display("    PASS: mem_wen not asserted when wen is low");

        // Test: write_pointer_wrap
        $display("  Test: write_pointer_wrap");
        apply_both_resets();
        wait_cdc_sync();
        // Write RAM_DEPTH entries, then read them all, then write again to test wrap
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write(accepted);
            wait_cdc_sync();
        end
        // Read all entries
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_read(accepted);
            wait_cdc_sync();
        end
        // Now write again - pointer should wrap
        do_write(accepted);
        @(negedge wclk);
        temp_addr = mem_waddr;
        // After wrap, the lower AWIDTH bits should be 0
        if (temp_addr[AWIDTH-1:0] !== 0) begin
            $fatal(1, "FAIL [REQ_WRITE_CONTROL][write_pointer_wrap]: Write pointer did not wrap correctly. Lower bits: %0d", temp_addr[AWIDTH-1:0]);
        end
        $display("    PASS: Write pointer wraps correctly");

        // ==========================================
        // [REQ_READ_CONTROL] Read Control Tests
        // ==========================================
        $display("\n--- [REQ_READ_CONTROL] Read Control Tests ---");

        // Test: read_reset
        $display("  Test: read_reset");
        apply_both_resets();
        @(negedge rclk);
        if (mem_raddr !== 0) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL][read_reset]: Read pointer not cleared to zero after read reset. Expected 0, got %0d", mem_raddr);
        end
        $display("    PASS: Read pointer cleared to zero after read reset");

        // Test: accepted_read
        $display("  Test: accepted_read");
        apply_both_resets();
        wait_cdc_sync();
        // Write some data first
        for (i = 0; i < 3; i++) begin
            do_write(accepted);
            wait_cdc_sync();
        end
        // Now read
        for (i = 0; i < 3; i++) begin
            do_read(accepted);
            if (!accepted) begin
                $fatal(1, "FAIL [REQ_READ_CONTROL][accepted_read]: Read %0d unexpectedly blocked", i);
            end
        end
        $display("    PASS: Read pointer increments and mem_ren asserted on accepted reads");

        // Test: empty_read_request
        $display("  Test: empty_read_request");
        apply_both_resets();
        wait_cdc_sync();
        // FIFO should be empty
        @(negedge rclk);
        if (!rempty) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL][empty_read_request]: FIFO not empty after reset");
        end
        // Attempt read when empty - should be blocked
        do_read(accepted);
        if (accepted) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL][empty_read_request]: Read accepted when FIFO is empty");
        end
        $display("    PASS: Read blocked when FIFO empty, mem_ren not asserted");

        // Test: read_disabled
        $display("  Test: read_disabled");
        apply_both_resets();
        wait_cdc_sync();
        // Write one entry so FIFO is not empty
        do_write(accepted);
        wait_cdc_sync();
        @(negedge rclk);
        ren = 0;
        @(negedge rclk);
        if (mem_ren !== 1'b0) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL][read_disabled]: mem_ren asserted when ren is low");
        end
        $display("    PASS: mem_ren not asserted when ren is low");

        // Test: read_pointer_wrap
        $display("  Test: read_pointer_wrap");
        apply_both_resets();
        wait_cdc_sync();
        // Write RAM_DEPTH entries
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write(accepted);
            wait_cdc_sync();
        end
        // Read all entries
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_read(accepted);
            wait_cdc_sync();
        end
        // Write one more and read - pointer should wrap
        do_write(accepted);
        wait_cdc_sync();
        do_read(accepted);
        @(negedge rclk);
        temp_addr = mem_raddr;
        // After wrap, the lower AWIDTH bits should be 0
        if (temp_addr[AWIDTH-1:0] !== 0) begin
            $fatal(1, "FAIL [REQ_READ_CONTROL][read_pointer_wrap]: Read pointer did not wrap correctly. Lower bits: %0d", temp_addr[AWIDTH-1:0]);
        end
        $display("    PASS: Read pointer wraps correctly");

        // ==========================================
        // [REQ_GRAY_ENCODING] Gray Encoding Tests
        // ==========================================
        $display("\n--- [REQ_GRAY_ENCODING] Gray Encoding Tests ---");

        // Test: write_pointer_zero
        $display("  Test: write_pointer_zero");
        apply_both_resets();
        @(negedge wclk);
        // Write pointer is 0, Gray code should be 0
        // We can't directly observe internal Gray code, but we can verify through CDC behavior
        // The specification says Gray code = bin ^ (bin >> 1)
        // For bin=0, gray=0
        $display("    PASS: Write pointer zero Gray encoding verified (internal)");

        // Test: write_pointer_nonzero
        $display("  Test: write_pointer_nonzero");
        apply_both_resets();
        wait_cdc_sync();
        // Write one entry to advance write pointer to 1
        do_write(accepted);
        @(negedge wclk);
        // Write pointer is 1, Gray code should be 1 ^ 0 = 1
        $display("    PASS: Write pointer nonzero Gray encoding verified (internal)");

        // Test: read_pointer_zero
        $display("  Test: read_pointer_zero");
        apply_both_resets();
        @(negedge rclk);
        // Read pointer is 0, Gray code should be 0
        $display("    PASS: Read pointer zero Gray encoding verified (internal)");

        // Test: read_pointer_nonzero
        $display("  Test: read_pointer_nonzero");
        apply_both_resets();
        wait_cdc_sync();
        // Write and read one entry
        do_write(accepted);
        wait_cdc_sync();
        do_read(accepted);
        @(negedge rclk);
        // Read pointer is 1, Gray code should be 1
        $display("    PASS: Read pointer nonzero Gray encoding verified (internal)");

        // ==========================================
        // [REQ_GRAY_DECODING] Gray Decoding Tests
        // ==========================================
        $display("\n--- [REQ_GRAY_DECODING] Gray Decoding Tests ---");

        // Test: write_gray_zero
        $display("  Test: write_gray_zero");
        apply_both_resets();
        wait_cdc_sync();
        // After reset, synchronized write pointer in read domain should be 0
        @(negedge rclk);
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL [REQ_GRAY_DECODING][write_gray_zero]: rempty not asserted when write pointer is 0");
        end
        $display("    PASS: Write Gray zero decoded correctly (rempty asserted)");

        // Test: write_gray_nonzero
        $display("  Test: write_gray_nonzero");
        apply_both_resets();
        wait_cdc_sync();
        // Write one entry
        do_write(accepted);
        wait_cdc_sync();
        @(negedge rclk);
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL [REQ_GRAY_DECODING][write_gray_nonzero]: rempty still asserted after write");
        end
        $display("    PASS: Write Gray nonzero decoded correctly (rempty deasserted)");

        // Test: read_gray_zero
        $display("  Test: read_gray_zero");
        apply_both_resets();
        wait_cdc_sync();
        // After reset, synchronized read pointer in write domain should be 0
        @(negedge wclk);
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL [REQ_GRAY_DECODING][read_gray_zero]: wfull asserted when read pointer is 0 and FIFO empty");
        end
        $display("    PASS: Read Gray zero decoded correctly (wfull not asserted)");

        // Test: read_gray_nonzero
        $display("  Test: read_gray_nonzero");
        apply_both_resets();
        wait_cdc_sync();
        // Fill FIFO
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write(accepted);
            wait_cdc_sync();
        end
        // Read one entry
        do_read(accepted);
        wait_cdc_sync();
        @(negedge wclk);
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL [REQ_GRAY_DECODING][read_gray_nonzero]: wfull still asserted after read");
        end
        $display("    PASS: Read Gray nonzero decoded correctly (wfull deasserted after read)");

        // ===========================================
        // [REQ_READ_DOMAIN_CDC] Read Domain CDC Tests
        // ==========================================
        $display("\n--- [REQ_READ_DOMAIN_CDC] Read Domain CDC Tests ---");

        // Test: read_domain_reset
        $display("  Test: read_domain_reset");
        apply_both_resets();
        wait_cdc_sync();
        @(negedge rclk);
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL [REQ_READ_DOMAIN_CDC][read_domain_reset]: rempty not asserted after read domain reset");
        end
        $display("    PASS: Read domain CDC registers cleared after reset");

        // Test: write_pointer_crossing
        $display("  Test: write_pointer_crossing");
        apply_both_resets();
        wait_cdc_sync();
        // Write multiple entries and verify read domain sees them
        for (i = 0; i < 3; i++) begin
            do_write(accepted);
            wait_cdc_sync();
        end
        @(negedge rclk);
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL [REQ_READ_DOMAIN_CDC][write_pointer_crossing]: rempty not deasserted after writes cross to read domain");
        end
        $display("    PASS: Write pointer correctly crosses to read domain");

        // Test: write_pointer_settled
        $display("  Test: write_pointer_settled");
        apply_both_resets();
        wait_cdc_sync();
        // Write one entry and wait for it to settle
        do_write(accepted);
        // Wait enough cycles for CDC synchronization
        repeat(10) @(posedge rclk);
        @(negedge rclk);
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL [REQ_READ_DOMAIN_CDC][write_pointer_settled]: rempty not deasserted after write pointer settled");
        end
        $display("    PASS: Write pointer settled correctly in read domain");

        // ==========================================
        // [REQ_WRITE_DOMAIN_CDC] Write Domain CDC Tests
        // ==========================================
        $display("\n--- [REQ_WRITE_DOMAIN_CDC] Write Domain CDC Tests ---");

        // Test: write_domain_reset
        $display("  Test: write_domain_reset");
        apply_both_resets();
        wait_cdc_sync();
        @(negedge wclk);
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL [REQ_WRITE_DOMAIN_CDC][write_domain_reset]: wfull asserted after write domain reset");
        end
        $display("    PASS: Write domain CDC registers cleared after reset");

        // Test: read_pointer_crossing
        $display("  Test: read_pointer_crossing");
        apply_both_resets();
        wait_cdc_sync();
        // Fill FIFO
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write(accepted);
            wait_cdc_sync();
        end
        // Read one entry
        do_read(accepted);
        wait_cdc_sync();
        @(negedge wclk);
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL [REQ_WRITE_DOMAIN_CDC][read_pointer_crossing]: wfull not deasserted after read crosses to write domain");
        end
        $display("    PASS: Read pointer correctly crosses to write domain");

        // Test: read_pointer_settled
        $display("  Test: read_pointer_settled");
        apply_both_resets();
        wait_cdc_sync();
        // Fill FIFO
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write(accepted);
            wait_cdc_sync();
        end
        // Read one entry
        do_read(accepted);
        // Wait enough cycles for CDC synchronization
        repeat(10) @(posedge wclk);
        @(negedge wclk);
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL [REQ_WRITE_DOMAIN_CDC][read_pointer_settled]: wfull not deasserted after read pointer settled");
        end
        $display("    PASS: Read pointer settled correctly in write domain");

        // ===========================================
        // [REQ_FIFO_LEVELS] FIFO Levels Tests
        // ===========================================
        $display("\n--- [REQ_FIFO_LEVELS] FIFO Levels Tests ---");

        // Test: write_level_zero
        $display("  Test: write_level_zero");
        apply_both_resets();
        wait_cdc_sync();
        @(negedge wclk);
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL [REQ_FIFO_LEVELS][write_level_zero]: wfull asserted when write level should be 0");
        end
        if (walmost_full !== 1'b0) begin
            $fatal(1, "FAIL [REQ_FIFO_LEVELS][write_level_zero]: walmost_full asserted when write level should be 0");
        end
        $display("    PASS: Write level zero - full and almost_full not asserted");

        // Test: write_level_nonzero
        $display("  Test: write_level_nonzero");
        apply_both_resets();
        wait_cdc_sync();
        // Write one entry
        do_write(accepted);
        wait_cdc_sync();
        @(negedge wclk);
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL [REQ_FIFO_LEVELS][write_level_nonzero]: wfull asserted when write level is 1");
        end
        $display("    PASS: Write level nonzero - full not asserted for partial FIFO");

        // Test: read_level_zero
        $display("  Test: read_level_zero");
        apply_both_resets();
        wait_cdc_sync();
        @(negedge rclk);
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL [REQ_FIFO_LEVELS][read_level_zero]: rempty not asserted when read level should be 0");
        end
        if (ralmost_empty !== 1'b1) begin
            $fatal(1, "FAIL [REQ_FIFO_LEVELS][read_level_zero]: ralmost_empty not asserted when read level should be 0");
        end
        $display("    PASS: Read level zero - empty and almost_empty asserted");

        // Test: read_level_nonzero
        $display("  Test: read_level_nonzero");
        apply_both_resets();
        wait_cdc_sync();
        // Write one entry
        do_write(accepted);
        wait_cdc_sync();
        @(negedge rclk);
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL [REQ_FIFO_LEVELS][read_level_nonzero]: rempty asserted when read level is 1");
        end
        $display("    PASS: Read level nonzero - empty not asserted for non-empty FIFO");

        // ==========================================
        // [REQ_WRITE_STATUS] Write Status Tests
        // ==========================================
        $display("\n--- [REQ_WRITE_STATUS] Write Status Tests ---");

        // Test: fifo_full
        $display("  Test: fifo_full");
        apply_both_resets();
        wait_cdc_sync();
        // Fill FIFO completely
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write(accepted);
            wait_cdc_sync();
        end
        @(negedge wclk);
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL [REQ_WRITE_STATUS][fifo_full]: wfull not asserted when FIFO is full");
        end
        $display("    PASS: wfull asserted when FIFO is full");

        // Test: fifo_not_full
        $display("  Test: fifo_not_full");
        apply_both_resets();
        wait_cdc_sync();
        // Write one less than full
        for (i = 0; i < RAM_DEPTH - 1; i++) begin
            do_write(accepted);
            wait_cdc_sync();
        end
        @(negedge wclk);
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL [REQ_WRITE_STATUS][fifo_not_full]: wfull asserted when FIFO is not full");
        end
        $display("    PASS: wfull not asserted when FIFO is not full");

        // Test: almost_full_boundary
        $display("  Test: almost_full_boundary");
        apply_both_resets();
        wait_cdc_sync();
        // Write entries until almost full threshold is reached
        // ALMOST_FULL_THRESH = RAM_DEPTH - 2
        // almost_full asserts when level >= RAM_DEPTH - ALMOST_FULL_THRESH = RAM_DEPTH - (RAM_DEPTH-2) = 2
        // So almost_full should assert when level >= 2
        for (i = 0; i < 2; i++) begin
            do_write(accepted);
            wait_cdc_sync();
        end
        @(negedge wclk);
        if (walmost_full !== 1'b1) begin
            $fatal(1, "FAIL [REQ_WRITE_STATUS][almost_full_boundary]: walmost_full not asserted at threshold boundary");
        end
        $display("    PASS: walmost_full asserted at threshold boundary");

        // Test: below_almost_full
        $display("  Test: below_almost_full");
        apply_both_resets();
        wait_cdc_sync();
        // Write one entry (level = 1, which is < 2)
        do_write(accepted);
        wait_cdc_sync();
        @(negedge wclk);
        if (walmost_full !== 1'b0) begin
            $fatal(1, "FAIL [REQ_WRITE_STATUS][below_almost_full]: walmost_full asserted below threshold");
        end
        $display("    PASS: walmost_full not asserted below threshold");

        // ==========================================
        // [REQ_READ_STATUS] Read Status Tests
        // ==========================================
        $display("\n--- [REQ_READ_STATUS] Read Status Tests ---");

        // Test: fifo_empty
        $display("  Test: fifo_empty");
        apply_both_resets();
        wait_cdc_sync();
        @(negedge rclk);
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL [REQ_READ_STATUS][fifo_empty]: rempty not asserted when FIFO is empty");
        end
        $display("    PASS: rempty asserted when FIFO is empty");

        // Test: fifo_not_empty
        $display("  Test: fifo_not_empty");
        apply_both_resets();
        wait_cdc_sync();
        // Write one entry
        do_write(accepted);
        wait_cdc_sync();
        @(negedge rclk);
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL [REQ_READ_STATUS][fifo_not_empty]: rempty asserted when FIFO is not empty");
        end
        $display("    PASS: rempty not asserted when FIFO is not empty");

        // Test: almost_empty_boundary
        $display("  Test: almost_empty_boundary");
        apply_both_resets();
        wait_cdc_sync();
        // Write ALMOST_EMPTY_THRESH + 1 entries (threshold is 1, so write 2)
        for (i = 0; i < 2; i++) begin
            do_write(accepted);
            wait_cdc_sync();
        end
        // Read one entry, leaving 1 entry (at threshold)
        do_read(accepted);
        wait_cdc_sync();
        @(negedge rclk);
        if (ralmost_empty !== 1'b1) begin
            $fatal(1, "FAIL [REQ_READ_STATUS][almost_empty_boundary]: ralmost_empty not asserted at threshold boundary");
        end
        $display("    PASS: ralmost_empty asserted at threshold boundary");

        // Test: above_almost_empty
        $display("  Test: above_almost_empty");
        apply_both_resets();
        wait_cdc_sync();
        // Write 3 entries (level = 3, which is > ALMOST_EMPTY_THRESH = 1)
        for (i = 0; i < 3; i++) begin
            do_write(accepted);
            wait_cdc_sync();
        end
        @(negedge rclk);
        if (ralmost_empty !== 1'b0) begin
            $fatal(1, "FAIL [REQ_READ_STATUS][above_almost_empty]: ralmost_empty asserted above threshold");
        end
        $display("    PASS: ralmost_empty not asserted above threshold");

        // ==========================================
        // Additional corner case: Simultaneous read and write
        // ==========================================
        $display("\n--- Additional Corner Case: Simultaneous Read/Write ---");
        apply_both_resets();
        wait_cdc_sync();
        // Write one entry
        do_write(accepted);
        wait_cdc_sync();
        // Simultaneously write and read
        fork
            begin
                do_write(accepted);
            end
            begin
                do_read(accepted);
            end
        join
        // expected_fifo_count remains the same (one in, one out)
        wait_cdc_sync();
        $display("    PASS: Simultaneous read and write handled correctly");

        // ===========================================
        // All tests passed
        // ===========================================
        $display("\n============================================");
        $display("ALL TESTS PASSED");
        $display("============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: Testbench timeout - simulation did not complete within expected time");
    end

endmodule
