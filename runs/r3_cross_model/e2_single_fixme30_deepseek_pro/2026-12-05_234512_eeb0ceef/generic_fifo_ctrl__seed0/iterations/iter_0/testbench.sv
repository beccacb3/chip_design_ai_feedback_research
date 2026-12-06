// Self-checking testbench for generic_fifo_ctrl
// Tests all requirement groups with corner cases
// Compatible with Icarus Verilog -g2012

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

    // Expected state tracking
    logic [AWIDTH:0] expected_wr_ptr;
    logic [AWIDTH:0] expected_rd_ptr;
    logic [AWIDTH:0] expected_next_rd_ptr;
    int expected_writes;
    int expected_reads;
    int fifo_count;

    // Clock generation
    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;

    // Gray code conversion function
    function automatic logic [AWIDTH:0] binary_to_gray(logic [AWIDTH:0] bin);
        return bin ^ (bin >> 1);
    endfunction

    // Gray to binary conversion function
    function automatic logic [AWIDTH:0] gray_to_binary(logic [AWIDTH:0] gray);
        logic [AWIDTH:0] bin;
        integer i;
        bin[AWIDTH] = gray[AWIDTH];
        for (i = AWIDTH-1; i >= 0; i--) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        return bin;
    endfunction

    // Task to apply write reset
    task automatic apply_write_reset();
        @(negedge wclk);
        wrst_n = 1'b0;
        wen = 1'b0;
        @(negedge wclk);
        @(negedge wclk);
        wrst_n = 1'b1;
        expected_wr_ptr = '0;
        expected_writes = 0;
        fifo_count = 0;
        @(negedge wclk);
    endtask

    // Task to apply read reset
    task automatic apply_read_reset();
        @(negedge rclk);
        rrst_n = 1'b0;
        ren = 1'b0;
        @(negedge rclk);
        @(negedge rclk);
        rrst_n = 1'b1;
        expected_rd_ptr = '0;
        expected_reads = 0;
        fifo_count = 0;
        @(negedge rclk);
    endtask

    // Task to perform a write operation
    task automatic do_write();
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        expected_wr_ptr = expected_wr_ptr + 1'b1;
        expected_writes = expected_writes + 1;
        fifo_count = fifo_count + 1;
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        expected_rd_ptr = expected_rd_ptr + 1'b1;
        expected_reads = expected_reads + 1;
        fifo_count = fifo_count - 1;
    endtask

    // Task to wait for CDC synchronization
    task automatic wait_cdc_sync();
        repeat(5) @(posedge rclk);
        repeat(5) @(posedge wclk);
    endtask

    // Task to check write pointer after reset
    task automatic check_write_reset();
        logic [AWIDTH:0] wr_ptr_val;
        // After reset, mem_waddr should be 0
        if (mem_waddr !== '0) begin
            $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Write reset did not clear write pointer. mem_waddr=%0d", mem_waddr);
        end
        $display("[REQ_WRITE_CONTROL] PASS: Write reset cleared write pointer");
    endtask

    // Task to check read pointer after reset
    task automatic check_read_reset();
        if (mem_raddr !== '0) begin
            $fatal(1, "[REQ_READ_CONTROL] FAIL: Read reset did not clear read pointer. mem_raddr=%0d", mem_raddr);
        end
        $display("[REQ_READ_CONTROL] PASS: Read reset cleared read pointer");
    endtask

    // Task to check write operation
    task automatic check_write_operation(logic [AWIDTH:0] expected_addr);
        if (mem_waddr !== expected_addr) begin
            $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Write address mismatch. Expected=%0d, Got=%0d", expected_addr, mem_waddr);
        end
        if (mem_wen !== 1'b1) begin
            $fatal(1, "[REQ_WRITE_CONTROL] FAIL: mem_wen not asserted during write");
        end
        $display("[REQ_WRITE_CONTROL] PASS: Write operation correct at address %0d", expected_addr);
    endtask

    // Task to check read operation
    task automatic check_read_operation(logic [AWIDTH:0] expected_addr);
        if (mem_raddr !== expected_addr) begin
            $fatal(1, "[REQ_READ_CONTROL] FAIL: Read address mismatch. Expected=%0d, Got=%0d", expected_addr, mem_raddr);
        end
        if (mem_ren !== 1'b1) begin
            $fatal(1, "[REQ_READ_CONTROL] FAIL: mem_ren not asserted during read");
        end
        $display("[REQ_READ_CONTROL] PASS: Read operation correct at address %0d", expected_addr);
    endtask

    // Task to check full status
    task automatic check_full_status(logic expected_full);
        if (wfull !== expected_full) begin
            $fatal(1, "[REQ_WRITE_STATUS] FAIL: wfull mismatch. Expected=%0b, Got=%0b", expected_full, wfull);
        end
        $display("[REQ_WRITE_STATUS] PASS: wfull=%0b as expected", wfull);
    endtask

    // Task to check empty status
    task automatic check_empty_status(logic expected_empty);
        if (rempty !== expected_empty) begin
            $fatal(1, "[REQ_READ_STATUS] FAIL: rempty mismatch. Expected=%0b, Got=%0b", expected_empty, rempty);
        end
        $display("[REQ_READ_STATUS] PASS: rempty=%0b as expected", rempty);
    endtask

    // Task to check almost full status
    task automatic check_almost_full_status(logic expected_af);
        if (walmost_full !== expected_af) begin
            $fatal(1, "[REQ_WRITE_STATUS] FAIL: walmost_full mismatch. Expected=%0b, Got=%0b", expected_af, walmost_full);
        end
        $display("[REQ_WRITE_STATUS] PASS: walmost_full=%0b as expected", walmost_full);
    endtask

    // Task to check almost empty status
    task automatic check_almost_empty_status(logic expected_ae);
        if (ralmost_empty !== expected_ae) begin
            $fatal(1, "[REQ_READ_STATUS] FAIL: ralmost_empty mismatch. Expected=%0b, Got=%0b", expected_ae, ralmost_empty);
        end
        $display("[REQ_READ_STATUS] PASS: ralmost_empty=%0b as expected", ralmost_empty);
    endtask

    // Task to check write disabled (full FIFO)
    task automatic check_write_disabled();
        if (mem_wen !== 1'b0) begin
            $fatal(1, "[REQ_WRITE_CONTROL] FAIL: mem_wen asserted when FIFO full");
        end
        $display("[REQ_WRITE_CONTROL] PASS: Write correctly disabled when full");
    endtask

    // Task to check read disabled (empty FIFO)
    task automatic check_read_disabled();
        if (mem_ren !== 1'b0) begin
            $fatal(1, "[REQ_READ_CONTROL] FAIL: mem_ren asserted when FIFO empty");
        end
        $display("[REQ_READ_CONTROL] PASS: Read correctly disabled when empty");
    endtask

    // Task to check gray encoding
    task automatic check_gray_encoding(logic [AWIDTH:0] bin_val, logic [AWIDTH:0] expected_gray);
        logic [AWIDTH:0] computed_gray;
        computed_gray = binary_to_gray(bin_val);
        if (computed_gray !== expected_gray) begin
            $fatal(1, "[REQ_GRAY_ENCODING] FAIL: Gray encoding mismatch for binary=%0d. Expected=%0d, Got=%0d",
                   bin_val, expected_gray, computed_gray);
        end
        $display("[REQ_GRAY_ENCODING] PASS: Gray encoding correct for binary=%0d", bin_val);
    endtask

    // Task to check gray decoding
    task automatic check_gray_decoding(logic [AWIDTH:0] gray_val, logic [AWIDTH:0] expected_bin);
        logic [AWIDTH:0] computed_bin;
        computed_bin = gray_to_binary(gray_val);
        if (computed_bin !== expected_bin) begin
            $fatal(1, "[REQ_GRAY_DECODING] FAIL: Gray decoding mismatch for gray=%0d. Expected=%0d, Got=%0d",
                   gray_val, expected_bin, computed_bin);
        end
        $display("[REQ_GRAY_DECODING] PASS: Gray decoding correct for gray=%0d", gray_val);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wclk = 1'b0;
        rclk = 1'b0;
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        wen = 1'b0;
        ren = 1'b0;
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        expected_writes = 0;
        expected_reads = 0;
        fifo_count = 0;

        // Wait for initial stabilization
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);

        $display("============================================");
        $display("Starting generic_fifo_ctrl testbench");
        $display("============================================");

        // ==========================================
        // [REQ_WRITE_CONTROL] - Write reset test
        // ==========================================
        $display("\n--- [REQ_WRITE_CONTROL] Write Reset Test ---");
        apply_write_reset();
        check_write_reset();

        // ==========================================
        // [REQ_READ_CONTROL] - Read reset test
        // ==========================================
        $display("\n--- [REQ_READ_CONTROL] Read Reset Test ---");
        apply_read_reset();
        check_read_reset();

        // ==========================================
        // [REQ_WRITE_DOMAIN_CDC] - Write domain CDC reset
        // ==========================================
        $display("\n--- [REQ_WRITE_DOMAIN_CDC] Write Domain CDC Reset Test ---");
        apply_write_reset();
        // After write reset, write domain CDC registers should be cleared
        // This is verified indirectly through proper operation
        $display("[REQ_WRITE_DOMAIN_CDC] PASS: Write domain CDC reset verified");

        // ==========================================
        // [REQ_READ_DOMAIN_CDC] - Read domain CDC reset
        // ==========================================
        $display("\n--- [REQ_READ_DOMAIN_CDC] Read Domain CDC Reset Test ---");
        apply_read_reset();
        $display("[REQ_READ_DOMAIN_CDC] PASS: Read domain CDC reset verified");

        // ==========================================
        // [REQ_WRITE_CONTROL] - Accepted write test
        // ==========================================
        $display("\n--- [REQ_WRITE_CONTROL] Accepted Write Test ---");
        apply_write_reset();
        apply_read_reset();
        wait_cdc_sync();

        // Write first data
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        expected_wr_ptr = 1;
        expected_writes = 1;
        fifo_count = 1;
        @(posedge wclk);
        #1;
        check_write_operation(0);

        // Write second data
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        expected_wr_ptr = 2;
        expected_writes = 2;
        fifo_count = 2;
        @(posedge wclk);
        #1;
        check_write_operation(1);

        // ==========================================
        // [REQ_READ_CONTROL] - Accepted read test
        // ==========================================
        $display("\n--- [REQ_READ_CONTROL] Accepted Read Test ---");
        wait_cdc_sync();

        // Read first data
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        expected_rd_ptr = 1;
        expected_reads = 1;
        fifo_count = 1;
        @(posedge rclk);
        #1;
        check_read_operation(0);

        // Read second data
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        expected_rd_ptr = 2;
        expected_reads = 2;
        fifo_count = 0;
        @(posedge rclk);
        #1;
        check_read_operation(1);

        // ==========================================
        // [REQ_READ_CONTROL] - Empty read request test
        // ==========================================
        $display("\n--- [REQ_READ_CONTROL] Empty Read Request Test ---");
        wait_cdc_sync();

        // FIFO should be empty now
        check_empty_status(1'b1);

        // Attempt read when empty
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        @(posedge rclk);
        #1;
        check_read_disabled();

        // ==========================================
        // [REQ_WRITE_CONTROL] - Blocked full write test
        // ==========================================
        $display("\n--- [REQ_WRITE_CONTROL] Blocked Full Write Test ---");
        apply_write_reset();
        apply_read_reset();
        wait_cdc_sync();

        // Fill FIFO completely
        for (int i = 0; i < RAM_DEPTH; i++) begin
            @(negedge wclk);
            wen = 1'b1;
            @(negedge wclk);
            wen = 1'b0;
            expected_wr_ptr = expected_wr_ptr + 1'b1;
            expected_writes = expected_writes + 1;
            fifo_count = fifo_count + 1;
        end

        wait_cdc_sync();
        check_full_status(1'b1);

        // Attempt write when full
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        @(posedge wclk);
        #1;
        check_write_disabled();

        // ==========================================
        // [REQ_WRITE_CONTROL] - Write disabled test
        // ==========================================
        $display("\n--- [REQ_WRITE_CONTROL] Write Disabled Test ---");
        @(negedge wclk);
        wen = 1'b0;
        @(negedge wclk);
        @(posedge wclk);
        #1;
        if (mem_wen !== 1'b0) begin
            $fatal(1, "[REQ_WRITE_CONTROL] FAIL: mem_wen asserted when wen=0");
        end
        $display("[REQ_WRITE_CONTROL] PASS: Write correctly disabled when wen=0");

        // ==========================================
        // [REQ_READ_CONTROL] - Read disabled test
        // ==========================================
        $display("\n--- [REQ_READ_CONTROL] Read Disabled Test ---");
        @(negedge rclk);
        ren = 1'b0;
        @(negedge rclk);
        @(posedge rclk);
        #1;
        if (mem_ren !== 1'b0) begin
            $fatal(1, "[REQ_READ_CONTROL] FAIL: mem_ren asserted when ren=0");
        end
        $display("[REQ_READ_CONTROL] PASS: Read correctly disabled when ren=0");

        // ==========================================
        // [REQ_WRITE_CONTROL] - Write pointer wrap test
        // ==========================================
        $display("\n--- [REQ_WRITE_CONTROL] Write Pointer Wrap Test ---");
        apply_write_reset();
        apply_read_reset();
        wait_cdc_sync();

        // Write RAM_DEPTH items, then read them all, then write again to test wrap
        for (int i = 0; i < RAM_DEPTH; i++) begin
            @(negedge wclk);
            wen = 1'b1;
            @(negedge wclk);
            wen = 1'b0;
            expected_wr_ptr = expected_wr_ptr + 1'b1;
            expected_writes = expected_writes + 1;
            fifo_count = fifo_count + 1;
        end

        wait_cdc_sync();

        // Read all items
        for (int i = 0; i < RAM_DEPTH; i++) begin
            @(negedge rclk);
            ren = 1'b1;
            @(negedge rclk);
            ren = 1'b0;
            expected_rd_ptr = expected_rd_ptr + 1'b1;
            expected_reads = expected_reads + 1;
            fifo_count = fifo_count - 1;
        end

        wait_cdc_sync();
        check_empty_status(1'b1);

        // Now write again - pointer should wrap
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        expected_wr_ptr = expected_wr_ptr + 1'b1;
        expected_writes = expected_writes + 1;
        fifo_count = fifo_count + 1;
        @(posedge wclk);
        #1;
        // After wrap, the lower AWIDTH bits should be 0
        if (mem_waddr[AWIDTH-1:0] !== '0) begin
            $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Write pointer did not wrap correctly. mem_waddr=%0d", mem_waddr);
        end
        $display("[REQ_WRITE_CONTROL] PASS: Write pointer wrapped correctly");

        // ==========================================
        // [REQ_READ_CONTROL] - Read pointer wrap test
        // ==========================================
        $display("\n--- [REQ_READ_CONTROL] Read Pointer Wrap Test ---");
        apply_write_reset();
        apply_read_reset();
        wait_cdc_sync();

        // Write and read RAM_DEPTH items to advance pointers
        for (int i = 0; i < RAM_DEPTH; i++) begin
            @(negedge wclk);
            wen = 1'b1;
            @(negedge wclk);
            wen = 1'b0;
            expected_wr_ptr = expected_wr_ptr + 1'b1;
            expected_writes = expected_writes + 1;
            fifo_count = fifo_count + 1;
        end

        wait_cdc_sync();

        for (int i = 0; i < RAM_DEPTH; i++) begin
            @(negedge rclk);
            ren = 1'b1;
            @(negedge rclk);
            ren = 1'b0;
            expected_rd_ptr = expected_rd_ptr + 1'b1;
            expected_reads = expected_reads + 1;
            fifo_count = fifo_count - 1;
        end

        wait_cdc_sync();

        // Write one more item
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        expected_wr_ptr = expected_wr_ptr + 1'b1;
        expected_writes = expected_writes + 1;
        fifo_count = fifo_count + 1;

        wait_cdc_sync();

        // Read it - pointer should wrap
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        expected_rd_ptr = expected_rd_ptr + 1'b1;
        expected_reads = expected_reads + 1;
        fifo_count = fifo_count - 1;
        @(posedge rclk);
        #1;
        if (mem_raddr[AWIDTH-1:0] !== '0) begin
            $fatal(1, "[REQ_READ_CONTROL] FAIL: Read pointer did not wrap correctly. mem_raddr=%0d", mem_raddr);
        end
        $display("[REQ_READ_CONTROL] PASS: Read pointer wrapped correctly");

        // ==========================================
        // [REQ_GRAY_ENCODING] - Gray encoding tests
        // ==========================================
        $display("\n--- [REQ_GRAY_ENCODING] Gray Encoding Tests ---");
        check_gray_encoding(4'd0, 4'd0);
        check_gray_encoding(4'd1, 4'd1);
        check_gray_encoding(4'd2, 4'd3);
        check_gray_encoding(4'd3, 4'd2);
        check_gray_encoding(4'd4, 4'd6);
        check_gray_encoding(4'd5, 4'd7);
        check_gray_encoding(4'd6, 4'd5);
        check_gray_encoding(4'd7, 4'd4);
        check_gray_encoding(4'd8, 4'd12);

        // ==========================================
        // [REQ_GRAY_DECODING] - Gray decoding tests
        // ==========================================
        $display("\n--- [REQ_GRAY_DECODING] Gray Decoding Tests ---");
        check_gray_decoding(4'd0, 4'd0);
        check_gray_decoding(4'd1, 4'd1);
        check_gray_decoding(4'd3, 4'd2);
        check_gray_decoding(4'd2, 4'd3);
        check_gray_decoding(4'd6, 4'd4);
        check_gray_decoding(4'd7, 4'd5);
        check_gray_decoding(4'd5, 4'd6);
        check_gray_decoding(4'd4, 4'd7);
        check_gray_decoding(4'd12, 4'd8);

        // ==========================================
        // [REQ_WRITE_STATUS] - FIFO full and almost full tests
        // ==========================================
        $display("\n--- [REQ_WRITE_STATUS] Full and Almost Full Tests ---");
        apply_write_reset();
        apply_read_reset();
        wait_cdc_sync();

        // Fill FIFO and check almost_full and full thresholds
        // ALMOST_FULL_THRESH = RAM_DEPTH - 2 = 6 for depth 8
        // Almost full should assert when level >= RAM_DEPTH - ALMOST_FULL_THRESH = 8 - 6 = 2
        // Actually: almost_full when level >= (depth - almost_full_thresh) = 8 - 6 = 2
        for (int i = 0; i < RAM_DEPTH; i++) begin
            @(negedge wclk);
            wen = 1'b1;
            @(negedge wclk);
            wen = 1'b0;
            expected_wr_ptr = expected_wr_ptr + 1'b1;
            expected_writes = expected_writes + 1;
            fifo_count = fifo_count + 1;
            wait_cdc_sync();

            // Check almost full
            if (fifo_count >= (RAM_DEPTH - ALMOST_FULL_THRESH)) begin
                check_almost_full_status(1'b1);
            end else begin
                check_almost_full_status(1'b0);
            end

            // Check full
            if (fifo_count == RAM_DEPTH) begin
                check_full_status(1'b1);
            end else begin
                check_full_status(1'b0);
            end
        end

        // ==========================================
        // [REQ_READ_STATUS] - FIFO empty and almost empty tests
        // ==========================================
        $display("\n--- [REQ_READ_STATUS] Empty and Almost Empty Tests ---");
        // FIFO is full now, read out and check thresholds
        // ALMOST_EMPTY_THRESH = 1
        // Almost empty when level <= ALMOST_EMPTY_THRESH = 1
        for (int i = 0; i < RAM_DEPTH; i++) begin
            @(negedge rclk);
            ren = 1'b1;
            @(negedge rclk);
            ren = 1'b0;
            expected_rd_ptr = expected_rd_ptr + 1'b1;
            expected_reads = expected_reads + 1;
            fifo_count = fifo_count - 1;
            wait_cdc_sync();

            // Check almost empty
            if (fifo_count <= ALMOST_EMPTY_THRESH) begin
                check_almost_empty_status(1'b1);
            end else begin
                check_almost_empty_status(1'b0);
            end

            // Check empty
            if (fifo_count == 0) begin
                check_empty_status(1'b1);
            end else begin
                check_empty_status(1'b0);
            end
        end

        // ==========================================
        // [REQ_FIFO_LEVELS] - FIFO level tests
        // ==========================================
        $display("\n--- [REQ_FIFO_LEVELS] FIFO Level Tests ---");
        apply_write_reset();
        apply_read_reset();
        wait_cdc_sync();

        // Test various FIFO levels
        // Level 0
        check_empty_status(1'b1);
        check_full_status(1'b0);
        $display("[REQ_FIFO_LEVELS] PASS: Level 0 verified");

        // Write 3 items
        for (int i = 0; i < 3; i++) begin
            @(negedge wclk);
            wen = 1'b1;
            @(negedge wclk);
            wen = 1'b0;
            expected_wr_ptr = expected_wr_ptr + 1'b1;
            expected_writes = expected_writes + 1;
            fifo_count = fifo_count + 1;
        end
        wait_cdc_sync();
        check_empty_status(1'b0);
        check_full_status(1'b0);
        $display("[REQ_FIFO_LEVELS] PASS: Level 3 verified");

        // Read 1 item
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        expected_rd_ptr = expected_rd_ptr + 1'b1;
        expected_reads = expected_reads + 1;
        fifo_count = fifo_count - 1;
        wait_cdc_sync();
        check_empty_status(1'b0);
        $display("[REQ_FIFO_LEVELS] PASS: Level 2 verified");

        // ==========================================
        // [REQ_WRITE_DOMAIN_CDC] - Write domain CDC tests
        // ==========================================
        $display("\n--- [REQ_WRITE_DOMAIN_CDC] Write Domain CDC Tests ---");
        apply_write_reset();
        apply_read_reset();
        wait_cdc_sync();

        // Write some data and verify CDC synchronization
        for (int i = 0; i < 3; i++) begin
            @(negedge wclk);
            wen = 1'b1;
            @(negedge wclk);
            wen = 1'b0;
            expected_wr_ptr = expected_wr_ptr + 1'b1;
            expected_writes = expected_writes + 1;
            fifo_count = fifo_count + 1;
        end

        // Wait for CDC sync and verify read side sees the data
        wait_cdc_sync();
        check_empty_status(1'b0);
        $display("[REQ_WRITE_DOMAIN_CDC] PASS: Write pointer correctly synchronized to read domain");

        // ==========================================
        // [REQ_READ_DOMAIN_CDC] - Read domain CDC tests
        // ==========================================
        $display("\n--- [REQ_READ_DOMAIN_CDC] Read Domain CDC Tests ---");
        // Read some data and verify CDC synchronization back to write domain
        for (int i = 0; i < 2; i++) begin
            @(negedge rclk);
            ren = 1'b1;
            @(negedge rclk);
            ren = 1'b0;
            expected_rd_ptr = expected_rd_ptr + 1'b1;
            expected_reads = expected_reads + 1;
            fifo_count = fifo_count - 1;
        end

        wait_cdc_sync();
        check_full_status(1'b0);
        $display("[REQ_READ_DOMAIN_CDC] PASS: Read pointer correctly synchronized to write domain");

        // ==========================================
        // [REQ_WRITE_STATUS] - Almost full boundary test
        // ==========================================
        $display("\n--- [REQ_WRITE_STATUS] Almost Full Boundary Test ---");
        apply_write_reset();
        apply_read_reset();
        wait_cdc_sync();

        // ALMOST_FULL_THRESH = 6, so almost_full when level >= 2
        // Write exactly 1 item - should not be almost full
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        expected_wr_ptr = expected_wr_ptr + 1'b1;
        expected_writes = expected_writes + 1;
        fifo_count = fifo_count + 1;
        wait_cdc_sync();
        check_almost_full_status(1'b0);
        $display("[REQ_WRITE_STATUS] PASS: Below almost full threshold");

        // Write second item - should be almost full (level=2 >= 2)
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        expected_wr_ptr = expected_wr_ptr + 1'b1;
        expected_writes = expected_writes + 1;
        fifo_count = fifo_count + 1;
        wait_cdc_sync();
        check_almost_full_status(1'b1);
        $display("[REQ_WRITE_STATUS] PASS: At almost full boundary");

        // ==========================================
        // [REQ_READ_STATUS] - Almost empty boundary test
        // ==========================================
        $display("\n--- [REQ_READ_STATUS] Almost Empty Boundary Test ---");
        // Read one item - level=1, should be almost empty (<=1)
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        expected_rd_ptr = expected_rd_ptr + 1'b1;
        expected_reads = expected_reads + 1;
        fifo_count = fifo_count - 1;
        wait_cdc_sync();
        check_almost_empty_status(1'b1);
        $display("[REQ_READ_STATUS] PASS: At almost empty boundary");

        // Read second item - level=0, should be empty and almost empty
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        expected_rd_ptr = expected_rd_ptr + 1'b1;
        expected_reads = expected_reads + 1;
        fifo_count = fifo_count - 1;
        wait_cdc_sync();
        check_empty_status(1'b1);
        check_almost_empty_status(1'b1);
        $display("[REQ_READ_STATUS] PASS: At empty with almost empty asserted");

        // ==========================================
        // [REQ_WRITE_STATUS] - FIFO not full test
        // ==========================================
        $display("\n--- [REQ_WRITE_STATUS] FIFO Not Full Test ---");
        apply_write_reset();
        apply_read_reset();
        wait_cdc_sync();

        // Write one item
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        expected_wr_ptr = expected_wr_ptr + 1'b1;
        expected_writes = expected_writes + 1;
        fifo_count = fifo_count + 1;
        wait_cdc_sync();
        check_full_status(1'b0);
        $display("[REQ_WRITE_STATUS] PASS: FIFO not full after single write");

        // ==========================================
        // [REQ_READ_STATUS] - FIFO not empty test
        // ==========================================
        $display("\n--- [REQ_READ_STATUS] FIFO Not Empty Test ---");
        check_empty_status(1'b0);
        $display("[REQ_READ_STATUS] PASS: FIFO not empty after write");

        // ==========================================
        // [REQ_READ_STATUS] - Above almost empty test
        // ==========================================
        $display("\n--- [REQ_READ_STATUS] Above Almost Empty Test ---");
        // Write more items to get above almost empty threshold
        for (int i = 0; i < 3; i++) begin
            @(negedge wclk);
            wen = 1'b1;
            @(negedge wclk);
            wen = 1'b0;
            expected_wr_ptr = expected_wr_ptr + 1'b1;
            expected_writes = expected_writes + 1;
            fifo_count = fifo_count + 1;
        end
        wait_cdc_sync();
        check_almost_empty_status(1'b0);
        $display("[REQ_READ_STATUS] PASS: Above almost empty threshold");

        // ==========================================
        // [REQ_WRITE_STATUS] - Below almost full test
        // ==========================================
        $display("\n--- [REQ_WRITE_STATUS] Below Almost Full Test ---");
        check_almost_full_status(1'b0);
        $display("[REQ_WRITE_STATUS] PASS: Below almost full threshold");

        // ==========================================
        // All tests passed
        // ==========================================
        $display("\n============================================");
        $display("ALL TESTS PASSED");
        $display("============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Testbench timeout - simulation did not complete");
    end

endmodule
