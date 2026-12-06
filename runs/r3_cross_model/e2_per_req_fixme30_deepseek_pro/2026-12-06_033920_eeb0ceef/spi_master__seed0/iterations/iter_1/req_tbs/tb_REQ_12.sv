module tb_REQ_12;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT interface signals
    logic clk;
    logic rst;
    wire [WORD_LEN-1:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;

    // Bidirectional data bus
    logic [WORD_LEN-1:0] data_drv;
    logic data_oe;
    assign data = data_oe ? data_drv : {WORD_LEN{1'bz}};

    // DUT instantiation
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
    ) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to drive data bus
    task drive_data(input logic [WORD_LEN-1:0] val);
        data_drv = val;
        data_oe = 1'b1;
    endtask

    task release_data();
        data_oe = 1'b0;
    endtask

    // Task to perform a write operation
    task do_write(input logic [WORD_LEN-1:0] val);
        @(negedge clk);
        drive_data(val);
        wr = 1'b1;
        @(negedge clk);
        wr = 1'b0;
        release_data();
    endtask

    // Task to wait until DUT is idle (SS high)
    task wait_idle();
        @(posedge clk);
        while (ss === 1'b0) begin
            @(posedge clk);
        end
        @(posedge clk);
    endtask

    // Task to reset DUT
    task do_reset();
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        release_data();
        repeat(4) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Task to sample MOSI at the correct SCK edge for a given SPI mode
    // Returns the sampled MOSI value
    task automatic sample_mosi_at_capture_edge(
        input logic [1:0] spi_mode,
        output logic sampled_bit
    );
        // Mode 0 (CPOL=0, CPHA=0): data captured on rising edge
        // Mode 1 (CPOL=0, CPHA=1): data captured on falling edge
        // Mode 2 (CPOL=1, CPHA=0): data captured on falling edge
        // Mode 3 (CPOL=1, CPHA=1): data captured on rising edge
        case (spi_mode)
            2'b00: @(posedge sck);
            2'b01: @(negedge sck);
            2'b10: @(negedge sck);
            2'b11: @(posedge sck);
            default: @(posedge sck);
        endcase
        // Small delay to avoid race on edge
        #1;
        sampled_bit = mosi;
    endtask

    // Task to verify a complete byte transmission on MOSI
    task verify_mosi_byte(
        input logic [WORD_LEN-1:0] expected_data,
        input logic lsb_first,
        input logic [1:0] spi_mode
    );
        logic expected_bit;
        integer i;
        logic [WORD_LEN-1:0] bit_index;

        for (i = 0; i < WORD_LEN; i = i + 1) begin
            if (lsb_first)
                bit_index = i;
            else
                bit_index = (WORD_LEN - 1) - i;

            expected_bit = expected_data[bit_index];

            automatic logic sampled;
            sample_mosi_at_capture_edge(spi_mode, sampled);

            if (sampled !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_12] MOSI bit %0d expected %b, got %b (data=0x%02h, lsb_first=%b, mode=%b)",
                       i, expected_bit, sampled, expected_data, lsb_first, spi_mode);
            end
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        do_reset();

        // ------------------------------------------------------------
        // Test 1: Verify MOSI is high when SS is deasserted (high)
        // ------------------------------------------------------------
        $display("Test 1: Check MOSI high when SS is deasserted");
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] SS expected high after reset, got %b", ss);
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high when SS deasserted, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 2: Verify MOSI reflects internal signal when SS is asserted
        // Mode 0, MSB first, data 0xA5
        // ------------------------------------------------------------
        $display("Test 2: Check MOSI with Mode 0, MSB first, data 0xA5");
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b1;

        do_write(8'hA5);

        // Wait for SS to go low
        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        // Verify all 8 bits at correct capture edges
        verify_mosi_byte(8'hA5, 1'b0, 2'b00);

        wait_idle();

        // Verify MOSI returns high after SS deasserts
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] SS expected high after transaction, got %b", ss);
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after SS deasserted, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 3: All-zero data pattern
        // ------------------------------------------------------------
        $display("Test 3: Check MOSI with all-zero data (Mode 0, MSB first)");
        do_write(8'h00);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'h00, 1'b0, 2'b00);

        wait_idle();

        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after all-zero transaction, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 4: All-ones data pattern
        // ------------------------------------------------------------
        $display("Test 4: Check MOSI with all-ones data (Mode 0, MSB first)");
        do_write(8'hFF);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'hFF, 1'b0, 2'b00);

        wait_idle();

        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after all-ones transaction, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 5: LSB first mode (Mode 0)
        // ------------------------------------------------------------
        $display("Test 5: Check MOSI with LSB first, data 0xC3");
        lsbfirst = 1'b1;
        mode = 2'b00;
        // 0xC3 = 11000011, LSB first: 1,1,0,0,0,0,1,1
        do_write(8'hC3);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'hC3, 1'b1, 2'b00);

        wait_idle();

        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after LSB-first transaction, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 6: SPI Mode 1 (CPOL=0, CPHA=1), MSB first
        // ------------------------------------------------------------
        $display("Test 6: Check MOSI with Mode 1, MSB first, data 0x5A");
        lsbfirst = 1'b0;
        mode = 2'b01;
        do_write(8'h5A);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'h5A, 1'b0, 2'b01);

        wait_idle();

        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after Mode 1 transaction, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 7: SPI Mode 2 (CPOL=1, CPHA=0), MSB first
        // ------------------------------------------------------------
        $display("Test 7: Check MOSI with Mode 2, MSB first, data 0x3C");
        mode = 2'b10;
        do_write(8'h3C);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'h3C, 1'b0, 2'b10);

        wait_idle();

        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after Mode 2 transaction, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 8: SPI Mode 3 (CPOL=1, CPHA=1), MSB first
        // ------------------------------------------------------------
        $display("Test 8: Check MOSI with Mode 3, MSB first, data 0x99");
        mode = 2'b11;
        do_write(8'h99);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'h99, 1'b0, 2'b11);

        wait_idle();

        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after Mode 3 transaction, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 9: LSB first with Mode 3
        // ------------------------------------------------------------
        $display("Test 9: Check MOSI with Mode 3, LSB first, data 0x0F");
        lsbfirst = 1'b1;
        mode = 2'b11;
        do_write(8'h0F);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        verify_mosi_byte(8'h0F, 1'b1, 2'b11);

        wait_idle();

        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after Mode 3 LSB-first transaction, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 10: Verify MOSI stays high during idle between transactions
        // ------------------------------------------------------------
        $display("Test 10: Check MOSI stays high during idle between transactions");
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high during idle, got %b", mosi);
        end

        // Do another transaction and verify MOSI returns high
        mode = 2'b00;
        lsbfirst = 1'b0;
        do_write(8'hAA);
        wait_idle();

        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after additional transaction, got %b", mosi);
        end

        // ------------------------------------------------------------
        // Test 11: Verify MOSI high when SS deasserted after reset with different config
        // ------------------------------------------------------------
        $display("Test 11: Check MOSI high after reconfiguration");
        do_reset();
        mode = 2'b11;
        lsbfirst = 1'b1;
        prescaller = 3'd2;

        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] SS expected high after reconfig reset, got %b", ss);
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI expected high after reconfig reset, got %b", mosi);
        end

        $display("PASS: [REQ_12]");
        $finish;
    end

endmodule
