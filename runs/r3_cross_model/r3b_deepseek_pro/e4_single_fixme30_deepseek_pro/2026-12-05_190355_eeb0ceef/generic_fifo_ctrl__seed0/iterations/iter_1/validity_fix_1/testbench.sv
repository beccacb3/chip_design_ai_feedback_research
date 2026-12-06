`timescale 1ns / 1ps

module tb_generic_fifo_ctrl;

    // =========================================================================
    // Parameters
    // =========================================================================
    localparam AWIDTH              = 3;
    localparam RAM_DEPTH           = (1 << AWIDTH);
    localparam EARLY_READ          = 0;
    localparam CLOCK_CROSSING      = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH  = RAM_DEPTH - 2;

    // =========================================================================
    // Signals
    // =========================================================================
    reg              wclk;
    reg              wrst_n;
    reg              wen;
    wire             wfull;
    wire             walmost_full;
    wire             mem_wen;
    wire [AWIDTH:0]  mem_waddr;
    reg              rclk;
    reg              rrst_n;
    reg              ren;
    wire             rempty;
    wire             ralmost_empty;
    wire             mem_ren;
    wire [AWIDTH:0]  mem_raddr;

    // =========================================================================
    // DUT Instantiation
    // =========================================================================
    generic_fifo_ctrl #(
        .AWIDTH              (AWIDTH),
        .RAM_DEPTH           (RAM_DEPTH),
        .EARLY_READ          (EARLY_READ),
        .CLOCK_CROSSING      (CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH (ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH  (ALMOST_FULL_THRESH)
    ) dut (
        .wclk          (wclk),
        .wrst_n        (wrst_n),
        .wen           (wen),
        .wfull         (wfull),
        .walmost_full  (walmost_full),
        .mem_wen       (mem_wen),
        .mem_waddr     (mem_waddr),
        .rclk          (rclk),
        .rrst_n        (rrst_n),
        .ren           (ren),
        .rempty        (rempty),
        .ralmost_empty (ralmost_empty),
        .mem_ren       (mem_ren),
        .mem_raddr     (mem_raddr)
    );

    // =========================================================================
    // Clock Generation
    // =========================================================================
    localparam WCLK_PERIOD = 10;
    localparam RCLK_PERIOD = 13;

    initial wclk = 1'b0;
    always #(WCLK_PERIOD/2) wclk = ~wclk;

    initial rclk = 1'b0;
    always #(RCLK_PERIOD/2) rclk = ~rclk;

    // =========================================================================
    // Expected State Tracking
    // =========================================================================
    reg [AWIDTH:0] exp_wr_ptr;
    reg [AWIDTH:0] exp_rd_ptr;
    reg [AWIDTH:0] exp_wr_gray;
    reg [AWIDTH:0] exp_rd_gray;
    reg [AWIDTH:0] exp_wr_gray_reg;
    reg [AWIDTH:0] exp_rd_gray_reg;
    reg [AWIDTH:0] exp_wr_gray_meta;
    reg [AWIDTH:0] exp_rd_gray_meta;
    reg [AWIDTH:0] exp_wr_gray_sync;
    reg [AWIDTH:0] exp_rd_gray_sync;
    reg [AWIDTH:0] exp_wck_rd_ptr;
    reg [AWIDTH:0] exp_rck_wr_ptr;
    reg [AWIDTH:0] exp_wck_level;
    reg [AWIDTH:0] exp_rck_level;
    reg            exp_wfull;
    reg            exp_walmost_full;
    reg            exp_rempty;
    reg            exp_ralmost_empty;
    reg            exp_mem_wen;
    reg [AWIDTH:0] exp_mem_waddr;
    reg            exp_mem_ren;
    reg [AWIDTH:0] exp_mem_raddr;

    // =========================================================================
    // Helper Functions
    // =========================================================================
    function [AWIDTH:0] binary_to_gray(input [AWIDTH:0] bin);
        binary_to_gray = bin ^ (bin >> 1);
    endfunction

    function [AWIDTH:0] gray_to_binary(input [AWIDTH:0] gray);
        integer i;
        reg [AWIDTH:0] bin;
        bin[AWIDTH] = gray[AWIDTH];
        for (i = AWIDTH-1; i >= 0; i = i - 1) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        gray_to_binary = bin;
    endfunction

    // =========================================================================
    // Update Expected State
    // =========================================================================
    task automatic update_expected_state();
        reg [AWIDTH:0] pre_wr_ptr;
        reg [AWIDTH:0] pre_rd_ptr;

        // Capture pre-increment pointers for address outputs
        pre_wr_ptr = exp_wr_ptr;
        pre_rd_ptr = exp_rd_ptr;

        // Write pointer sequential update
        if (!wrst_n) begin
            exp_wr_ptr = '0;
        end else if (wen && !exp_wfull) begin
            exp_wr_ptr = exp_wr_ptr + 1'b1;
        end

        // Read pointer sequential update
        if (!rrst_n) begin
            exp_rd_ptr = '0;
        end else if (ren && !exp_rempty) begin
            exp_rd_ptr = exp_rd_ptr + 1'b1;
        end

        // Gray encoding
        exp_wr_gray = binary_to_gray(exp_wr_ptr);
        exp_rd_gray = binary_to_gray(exp_rd_ptr);

        // CDC registers (write domain)
        if (!wrst_n) begin
            exp_wr_gray_reg  = '0;
            exp_rd_gray_meta = '0;
            exp_rd_gray_sync = '0;
        end else begin
            exp_wr_gray_reg  = exp_wr_gray;
            exp_rd_gray_meta = exp_rd_gray_reg;
            exp_rd_gray_sync = exp_rd_gray_meta;
        end

        // CDC registers (read domain)
        if (!rrst_n) begin
            exp_rd_gray_reg  = '0;
            exp_wr_gray_meta = '0;
            exp_wr_gray_sync = '0;
        end else begin
            exp_rd_gray_reg  = exp_rd_gray;
            exp_wr_gray_meta = exp_wr_gray_reg;
            exp_wr_gray_sync = exp_wr_gray_meta;
        end

        // Synchronized pointers
        exp_wck_rd_ptr = gray_to_binary(exp_rd_gray_sync);
        exp_rck_wr_ptr = gray_to_binary(exp_wr_gray_sync);

        // FIFO levels
        exp_wck_level = exp_wr_ptr - exp_wck_rd_ptr;
        exp_rck_level = exp_rck_wr_ptr - exp_rd_ptr;

        // Write status
        exp_wfull         = (exp_wck_level == RAM_DEPTH);
        exp_walmost_full  = (exp_wck_level >= (RAM_DEPTH - ALMOST_FULL_THRESH));

        // Read status
        exp_rempty        = (exp_rck_level == 0);
        exp_ralmost_empty = (exp_rck_level <= ALMOST_EMPTY_THRESH);

        // Memory write control (address from pre-increment pointer)
        exp_mem_wen   = wen && !exp_wfull;
        exp_mem_waddr = pre_wr_ptr;

        // Memory read control (EARLY_READ = 0, address from pre-increment pointer)
        exp_mem_ren   = ren;
        exp_mem_raddr = pre_rd_ptr;
    endtask

    // =========================================================================
    // Check and Report
    // =========================================================================
    task automatic check_outputs(string test_name);
        // Write pointer and address
        if (mem_waddr !== exp_mem_waddr) begin
            $fatal(1, "FAIL [%s]: mem_waddr mismatch. Expected %0d, got %0d", test_name, exp_mem_waddr, mem_waddr);
        end

        // Write enable
        if (mem_wen !== exp_mem_wen) begin
            $fatal(1, "FAIL [%s]: mem_wen mismatch. Expected %0b, got %0b", test_name, exp_mem_wen, mem_wen);
        end

        // Read pointer and address
        if (mem_raddr !== exp_mem_raddr) begin
            $fatal(1, "FAIL [%s]: mem_raddr mismatch. Expected %0d, got %0d", test_name, exp_mem_raddr, mem_raddr);
        end

        // Read enable
        if (mem_ren !== exp_mem_ren) begin
            $fatal(1, "FAIL [%s]: mem_ren mismatch. Expected %0b, got %0b", test_name, exp_mem_ren, mem_ren);
        end

        // Full
        if (wfull !== exp_wfull) begin
            $fatal(1, "FAIL [%s]: wfull mismatch. Expected %0b, got %0b", test_name, exp_wfull, wfull);
        end

        // Almost full
        if (walmost_full !== exp_walmost_full) begin
            $fatal(1, "FAIL [%s]: walmost_full mismatch. Expected %0b, got %0b", test_name, exp_walmost_full, walmost_full);
        end

        // Empty
        if (rempty !== exp_rempty) begin
            $fatal(1, "FAIL [%s]: rempty mismatch. Expected %0b, got %0b", test_name, exp_rempty, rempty);
        end

        // Almost empty
        if (ralmost_empty !== exp_ralmost_empty) begin
            $fatal(1, "FAIL [%s]: ralmost_empty mismatch. Expected %0b, got %0b", test_name, exp_ralmost_empty, ralmost_empty);
        end
    endtask

    // =========================================================================
    // Clock Domain Crossing Synchronization Wait
    // =========================================================================
    task automatic wait_write_to_read_sync();
        // Wait enough read clock cycles for write pointer to propagate
        // through the two-stage synchronizer plus one extra cycle for safety
        repeat (4) @(posedge rclk);
    endtask

    task automatic wait_read_to_write_sync();
        // Wait enough write clock cycles for read pointer to propagate
        // through the two-stage synchronizer plus one extra cycle for safety
        repeat (4) @(posedge wclk);
    endtask

    // =========================================================================
    // Test Procedures
    // =========================================================================

    // -------------------------------------------------------------------------
    // [REQ_WRITE_CONTROL] Write Reset
    // -------------------------------------------------------------------------
    task automatic test_write_reset();
        // Initialize
        wrst_n = 1'b0;
        wen    = 1'b0;
        rrst_n = 1'b0;
        ren    = 1'b0;
        @(posedge wclk);
        @(posedge rclk);

        // Assert write reset
        wrst_n = 1'b0;
        @(posedge wclk);
        update_expected_state();
        check_outputs("test_write_reset");

        // Deassert write reset
        wrst_n = 1'b1;
        @(posedge wclk);
        update_expected_state();
        check_outputs("test_write_reset_deassert");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_WRITE_CONTROL] Accepted Write
    // -------------------------------------------------------------------------
    task automatic test_accepted_write();
        integer i;
        // Reset both domains
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Perform writes
        for (i = 0; i < RAM_DEPTH; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
            // Wait for write pointer to propagate to read domain before checking
            // read-domain status signals (rempty, ralmost_empty)
            wait_write_to_read_sync();
            update_expected_state();
            check_outputs($sformatf("test_accepted_write_%0d", i));
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_WRITE_CONTROL] Blocked Full Write
    // -------------------------------------------------------------------------
    task automatic test_blocked_full_write();
        integer i;
        // Reset and fill FIFO
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Fill FIFO completely
        for (i = 0; i < RAM_DEPTH; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
        end

        // Wait for write pointer to propagate to read domain
        wait_write_to_read_sync();
        update_expected_state();

        // Attempt write when full
        wen = 1'b1;
        @(posedge wclk);
        update_expected_state();
        check_outputs("test_blocked_full_write");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_WRITE_CONTROL] Write Disabled
    // -------------------------------------------------------------------------
    task automatic test_write_disabled();
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Keep wen low
        wen = 1'b0;
        @(posedge wclk);
        update_expected_state();
        check_outputs("test_write_disabled");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_WRITE_CONTROL] Write Pointer Wrap
    // -------------------------------------------------------------------------
    task automatic test_write_pointer_wrap();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Write RAM_DEPTH+1 times, but read in between to allow wrap
        for (i = 0; i < RAM_DEPTH + 2; i = i + 1) begin
            // Write one
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
            wait_write_to_read_sync();
            update_expected_state();
            check_outputs($sformatf("test_write_pointer_wrap_wr_%0d", i));

            // Read one to make space
            ren = 1'b1;
            @(posedge rclk);
            update_expected_state();
            wait_read_to_write_sync();
            update_expected_state();
            check_outputs($sformatf("test_write_pointer_wrap_rd_%0d", i));
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_READ_CONTROL] Read Reset
    // -------------------------------------------------------------------------
    task automatic test_read_reset();
        // Initialize
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);

        // Assert read reset
        rrst_n = 1'b0;
        @(posedge rclk);
        update_expected_state();
        check_outputs("test_read_reset");

        // Deassert read reset
        rrst_n = 1'b1;
        @(posedge rclk);
        update_expected_state();
        check_outputs("test_read_reset_deassert");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_READ_CONTROL] Accepted Read
    // -------------------------------------------------------------------------
    task automatic test_accepted_read();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Write some data
        for (i = 0; i < 4; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
        end
        wait_write_to_read_sync();
        update_expected_state();

        // Read data
        for (i = 0; i < 4; i = i + 1) begin
            ren = 1'b1;
            @(posedge rclk);
            update_expected_state();
            // Wait for read pointer to propagate to write domain before checking
            // write-domain status signals (wfull, walmost_full)
            wait_read_to_write_sync();
            update_expected_state();
            check_outputs($sformatf("test_accepted_read_%0d", i));
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_READ_CONTROL] Empty Read Request
    // -------------------------------------------------------------------------
    task automatic test_empty_read_request();
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Attempt read when empty
        ren = 1'b1;
        @(posedge rclk);
        update_expected_state();
        check_outputs("test_empty_read_request");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_READ_CONTROL] Read Disabled
    // -------------------------------------------------------------------------
    task automatic test_read_disabled();
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Write one
        wen = 1'b1;
        @(posedge wclk);
        update_expected_state();
        wait_write_to_read_sync();
        update_expected_state();

        // Keep ren low
        ren = 1'b0;
        @(posedge rclk);
        update_expected_state();
        check_outputs("test_read_disabled");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_READ_CONTROL] Read Pointer Wrap
    // -------------------------------------------------------------------------
    task automatic test_read_pointer_wrap();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Write RAM_DEPTH+2 items, reading in between
        for (i = 0; i < RAM_DEPTH + 2; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
            wait_write_to_read_sync();
            update_expected_state();

            ren = 1'b1;
            @(posedge rclk);
            update_expected_state();
            wait_read_to_write_sync();
            update_expected_state();
            check_outputs($sformatf("test_read_pointer_wrap_%0d", i));
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_GRAY_ENCODING] Write Pointer Gray Encoding
    // -------------------------------------------------------------------------
    task automatic test_write_gray_encoding();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Check zero
        if (exp_wr_gray !== binary_to_gray(exp_wr_ptr)) begin
            $fatal(1, "FAIL [test_write_gray_encoding_zero]: Gray encoding mismatch");
        end

        // Write several values and check Gray encoding
        for (i = 0; i < 5; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
            if (exp_wr_gray !== binary_to_gray(exp_wr_ptr)) begin
                $fatal(1, "FAIL [test_write_gray_encoding_nonzero_%0d]: Gray encoding mismatch", i);
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_GRAY_ENCODING] Read Pointer Gray Encoding
    // -------------------------------------------------------------------------
    task automatic test_read_gray_encoding();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Check zero
        if (exp_rd_gray !== binary_to_gray(exp_rd_ptr)) begin
            $fatal(1, "FAIL [test_read_gray_encoding_zero]: Gray encoding mismatch");
        end

        // Write and read several values
        for (i = 0; i < 5; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
            wait_write_to_read_sync();
            update_expected_state();

            ren = 1'b1;
            @(posedge rclk);
            update_expected_state();
            if (exp_rd_gray !== binary_to_gray(exp_rd_ptr)) begin
                $fatal(1, "FAIL [test_read_gray_encoding_nonzero_%0d]: Gray encoding mismatch", i);
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_GRAY_DECODING] Write Gray Decoding
    // -------------------------------------------------------------------------
    task automatic test_write_gray_decoding();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Check zero
        if (exp_rck_wr_ptr !== gray_to_binary(exp_wr_gray_sync)) begin
            $fatal(1, "FAIL [test_write_gray_decoding_zero]: Gray decoding mismatch");
        end

        // Write several values
        for (i = 0; i < 5; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
            wait_write_to_read_sync();
            update_expected_state();
            if (exp_rck_wr_ptr !== gray_to_binary(exp_wr_gray_sync)) begin
                $fatal(1, "FAIL [test_write_gray_decoding_nonzero_%0d]: Gray decoding mismatch", i);
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_GRAY_DECODING] Read Gray Decoding
    // -------------------------------------------------------------------------
    task automatic test_read_gray_decoding();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Check zero
        if (exp_wck_rd_ptr !== gray_to_binary(exp_rd_gray_sync)) begin
            $fatal(1, "FAIL [test_read_gray_decoding_zero]: Gray decoding mismatch");
        end

        // Write and read several values
        for (i = 0; i < 5; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
            wait_write_to_read_sync();
            update_expected_state();

            ren = 1'b1;
            @(posedge rclk);
            update_expected_state();
            wait_read_to_write_sync();
            update_expected_state();
            if (exp_wck_rd_ptr !== gray_to_binary(exp_rd_gray_sync)) begin
                $fatal(1, "FAIL [test_read_gray_decoding_nonzero_%0d]: Gray decoding mismatch", i);
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_READ_DOMAIN_CDC] Read Domain Reset
    // -------------------------------------------------------------------------
    task automatic test_read_domain_reset();
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Check read domain CDC registers are zero
        if (exp_rd_gray_reg !== '0) begin
            $fatal(1, "FAIL [test_read_domain_reset]: rd_gray_reg not zero");
        end
        if (exp_wr_gray_meta !== '0) begin
            $fatal(1, "FAIL [test_read_domain_reset]: wr_gray_meta not zero");
        end
        if (exp_wr_gray_sync !== '0) begin
            $fatal(1, "FAIL [test_read_domain_reset]: wr_gray_sync not zero");
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_READ_DOMAIN_CDC] Write Pointer Crossing
    // -------------------------------------------------------------------------
    task automatic test_write_pointer_crossing();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Write several values and check CDC propagation
        for (i = 0; i < 3; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
            wait_write_to_read_sync();
            update_expected_state();
            check_outputs($sformatf("test_write_pointer_crossing_%0d", i));
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_READ_DOMAIN_CDC] Write Pointer Settled
    // -------------------------------------------------------------------------
    task automatic test_write_pointer_settled();
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Write one
        wen = 1'b1;
        @(posedge wclk);
        update_expected_state();

        // Wait for synchronization
        wait_write_to_read_sync();
        update_expected_state();
        check_outputs("test_write_pointer_settled");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_WRITE_DOMAIN_CDC] Write Domain Reset
    // -------------------------------------------------------------------------
    task automatic test_write_domain_reset();
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Check write domain CDC registers are zero
        if (exp_wr_gray_reg !== '0) begin
            $fatal(1, "FAIL [test_write_domain_reset]: wr_gray_reg not zero");
        end
        if (exp_rd_gray_meta !== '0) begin
            $fatal(1, "FAIL [test_write_domain_reset]: rd_gray_meta not zero");
        end
        if (exp_rd_gray_sync !== '0) begin
            $fatal(1, "FAIL [test_write_domain_reset]: rd_gray_sync not zero");
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_WRITE_DOMAIN_CDC] Read Pointer Crossing
    // -------------------------------------------------------------------------
    task automatic test_read_pointer_crossing();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Write and read several values
        for (i = 0; i < 3; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
            wait_write_to_read_sync();
            update_expected_state();

            ren = 1'b1;
            @(posedge rclk);
            update_expected_state();
            wait_read_to_write_sync();
            update_expected_state();
            check_outputs($sformatf("test_read_pointer_crossing_%0d", i));
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_WRITE_DOMAIN_CDC] Read Pointer Settled
    // -------------------------------------------------------------------------
    task automatic test_read_pointer_settled();
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Write one
        wen = 1'b1;
        @(posedge wclk);
        update_expected_state();
        wait_write_to_read_sync();
        update_expected_state();

        // Read one
        ren = 1'b1;
        @(posedge rclk);
        update_expected_state();

        // Wait for synchronization
        wait_read_to_write_sync();
        update_expected_state();
        check_outputs("test_read_pointer_settled");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_FIFO_LEVELS] Write Level Zero
    // -------------------------------------------------------------------------
    task automatic test_write_level_zero();
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        if (exp_wck_level !== 0) begin
            $fatal(1, "FAIL [test_write_level_zero]: Write level not zero");
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_FIFO_LEVELS] Write Level Nonzero
    // -------------------------------------------------------------------------
    task automatic test_write_level_nonzero();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Write several values
        for (i = 0; i < 3; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
            if (exp_wck_level !== i + 1) begin
                $fatal(1, "FAIL [test_write_level_nonzero_%0d]: Write level mismatch", i);
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_FIFO_LEVELS] Read Level Zero
    // -------------------------------------------------------------------------
    task automatic test_read_level_zero();
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        if (exp_rck_level !== 0) begin
            $fatal(1, "FAIL [test_read_level_zero]: Read level not zero");
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_FIFO_LEVELS] Read Level Nonzero
    // -------------------------------------------------------------------------
    task automatic test_read_level_nonzero();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Write several values
        for (i = 0; i < 3; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
            wait_write_to_read_sync();
            update_expected_state();
            if (exp_rck_level !== i + 1) begin
                $fatal(1, "FAIL [test_read_level_nonzero_%0d]: Read level mismatch", i);
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // [REQ_WRITE_STATUS] FIFO Full
    // -------------------------------------------------------------------------
    task automatic test_fifo_full();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Fill FIFO
        for (i = 0; i < RAM_DEPTH; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
        end

        if (!exp_wfull) begin
            $fatal(1, "FAIL [test_fifo_full]: Full not asserted");
        end
        check_outputs("test_fifo_full");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_WRITE_STATUS] FIFO Not Full
    // -------------------------------------------------------------------------
    task automatic test_fifo_not_full();
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        if (exp_wfull) begin
            $fatal(1, "FAIL [test_fifo_not_full]: Full asserted when empty");
        end
        check_outputs("test_fifo_not_full");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_WRITE_STATUS] Almost Full Boundary
    // -------------------------------------------------------------------------
    task automatic test_almost_full_boundary();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Fill to almost full threshold
        for (i = 0; i < RAM_DEPTH - ALMOST_FULL_THRESH; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
        end

        if (!exp_walmost_full) begin
            $fatal(1, "FAIL [test_almost_full_boundary]: Almost full not asserted at boundary");
        end
        check_outputs("test_almost_full_boundary");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_WRITE_STATUS] Below Almost Full
    // -------------------------------------------------------------------------
    task automatic test_below_almost_full();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Fill to just below almost full threshold
        for (i = 0; i < RAM_DEPTH - ALMOST_FULL_THRESH - 1; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
        end

        if (exp_walmost_full) begin
            $fatal(1, "FAIL [test_below_almost_full]: Almost full asserted below threshold");
        end
        check_outputs("test_below_almost_full");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_READ_STATUS] FIFO Empty
    // -------------------------------------------------------------------------
    task automatic test_fifo_empty();
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        if (!exp_rempty) begin
            $fatal(1, "FAIL [test_fifo_empty]: Empty not asserted");
        end
        check_outputs("test_fifo_empty");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_READ_STATUS] FIFO Not Empty
    // -------------------------------------------------------------------------
    task automatic test_fifo_not_empty();
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Write one
        wen = 1'b1;
        @(posedge wclk);
        update_expected_state();
        wait_write_to_read_sync();
        update_expected_state();

        if (exp_rempty) begin
            $fatal(1, "FAIL [test_fifo_not_empty]: Empty asserted when not empty");
        end
        check_outputs("test_fifo_not_empty");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_READ_STATUS] Almost Empty Boundary
    // -------------------------------------------------------------------------
    task automatic test_almost_empty_boundary();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Write ALMOST_EMPTY_THRESH items
        for (i = 0; i < ALMOST_EMPTY_THRESH; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
        end
        wait_write_to_read_sync();
        update_expected_state();

        if (!exp_ralmost_empty) begin
            $fatal(1, "FAIL [test_almost_empty_boundary]: Almost empty not asserted at boundary");
        end
        check_outputs("test_almost_empty_boundary");
    endtask

    // -------------------------------------------------------------------------
    // [REQ_READ_STATUS] Above Almost Empty
    // -------------------------------------------------------------------------
    task automatic test_above_almost_empty();
        integer i;
        // Reset
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        @(posedge wclk);
        @(posedge rclk);
        update_expected_state();

        // Write ALMOST_EMPTY_THRESH + 1 items
        for (i = 0; i < ALMOST_EMPTY_THRESH + 1; i = i + 1) begin
            wen = 1'b1;
            @(posedge wclk);
            update_expected_state();
        end
        wait_write_to_read_sync();
        update_expected_state();

        if (exp_ralmost_empty) begin
            $fatal(1, "FAIL [test_above_almost_empty]: Almost empty asserted above threshold");
        end
        check_outputs("test_above_almost_empty");
    endtask

    // =========================================================================
    // Main Test Sequence
    // =========================================================================
    initial begin
        $display("Starting generic_fifo_ctrl testbench...");

        // Initialize signals
        wrst_n = 1'b1;
        wen    = 1'b0;
        rrst_n = 1'b1;
        ren    = 1'b0;

        // Initialize expected state
        exp_wr_ptr       = '0;
        exp_rd_ptr       = '0;
        exp_wr_gray      = '0;
        exp_rd_gray      = '0;
        exp_wr_gray_reg  = '0;
        exp_rd_gray_reg  = '0;
        exp_wr_gray_meta = '0;
        exp_rd_gray_meta = '0;
        exp_wr_gray_sync = '0;
        exp_rd_gray_sync = '0;
        exp_wck_rd_ptr   = '0;
        exp_rck_wr_ptr   = '0;
        exp_wck_level    = '0;
        exp_rck_level    = '0;
        exp_wfull        = 1'b0;
        exp_walmost_full = 1'b0;
        exp_rempty       = 1'b1;
        exp_ralmost_empty = 1'b1;
        exp_mem_wen      = 1'b0;
        exp_mem_waddr    = '0;
        exp_mem_ren      = 1'b0;
        exp_mem_raddr    = '0;

        // Wait for initial stabilization
        repeat (2) @(posedge wclk);
        repeat (2) @(posedge rclk);

        // Run all tests
        test_write_reset();
        test_accepted_write();
        test_blocked_full_write();
        test_write_disabled();
        test_write_pointer_wrap();

        test_read_reset();
        test_accepted_read();
        test_empty_read_request();
        test_read_disabled();
        test_read_pointer_wrap();

        test_write_gray_encoding();
        test_read_gray_encoding();

        test_write_gray_decoding();
        test_read_gray_decoding();

        test_read_domain_reset();
        test_write_pointer_crossing();
        test_write_pointer_settled();

        test_write_domain_reset();
        test_read_pointer_crossing();
        test_read_pointer_settled();

        test_write_level_zero();
        test_write_level_nonzero();
        test_read_level_zero();
        test_read_level_nonzero();

        test_fifo_full();
        test_fifo_not_full();
        test_almost_full_boundary();
        test_below_almost_full();

        test_fifo_empty();
        test_fifo_not_empty();
        test_almost_empty_boundary();
        test_above_almost_empty();

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
