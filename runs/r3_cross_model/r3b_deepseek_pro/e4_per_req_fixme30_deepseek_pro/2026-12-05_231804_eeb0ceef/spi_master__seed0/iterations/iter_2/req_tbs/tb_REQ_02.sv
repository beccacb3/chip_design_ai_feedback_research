module tb_REQ_02;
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

    // Bidirectional data bus driver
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

    // Task to apply reset
    task automatic apply_reset;
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_oe <= 1'b0;
        data_drv <= '0;
        prescaller <= 3'b000;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        res_senderr <= 1'b0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to perform a write operation
    task automatic do_write(
        input [WORD_LEN-1:0] write_data,
        input [2:0] write_prescaler,
        input write_lsbfirst,
        input [1:0] write_mode
    );
        // Drive data bus
        data_oe <= 1'b1;
        data_drv <= write_data;
        // Set control signals
        prescaller <= write_prescaler;
        lsbfirst <= write_lsbfirst;
        mode <= write_mode;
        // Assert write
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        // Declare local variables before any procedural statements
        logic [WORD_LEN-1:0] test_data;
        logic [2:0] test_prescaler;
        logic test_lsbfirst;
        logic [1:0] test_mode;
        integer wait_count;

        // Initialize
        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        data_drv = '0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;

        // Apply reset
        repeat(2) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);

        // Test: write_when_empty
        $display("Starting REQ_02 test: write_when_empty");

        // Verify initial state: buffer should be empty after reset
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] After reset, buffempty should be 1, got %b", buffempty);
        end

        // Verify senderr is not asserted initially
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After reset, senderr should be 0, got %b", senderr);
        end

        // Perform a write when buffer is empty
        // Use specific values to verify they are captured
        test_data = 8'hA5;
        test_prescaler = 3'b101;
        test_lsbfirst = 1'b1;
        test_mode = 2'b10;

        do_write(test_data, test_prescaler, test_lsbfirst, test_mode);

        // Wait for DUT to process the write and update buffempty.
        // The DUT needs time to capture data, toggle buffer-full indicators,
        // and potentially start the SPI transaction. Wait up to 10 cycles
        // for buffempty to deassert, or fail if it doesn't.
        wait_count = 0;
        while (buffempty === 1'b1 && wait_count < 10) begin
            @(posedge clk);
            wait_count = wait_count + 1;
        end

        // After write, buffer should NOT be empty (buffempty = 0)
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After write when empty, buffempty should be 0, got %b (waited %0d cycles)", buffempty, wait_count);
        end

        // senderr should still be 0 (no error on successful write)
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After successful write, senderr should be 0, got %b", senderr);
        end

        // Verify that a second write (when buffer is full) causes senderr
        // This confirms the buffer-full flag was toggled correctly
        do_write(8'h3C, 3'b010, 1'b0, 2'b01);

        // Wait a cycle for senderr to update
        @(posedge clk);

        if (senderr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] Write to full buffer should set senderr, got %b", senderr);
        end

        // Clear senderr
        res_senderr <= 1'b1;
        @(posedge clk);
        res_senderr <= 1'b0;
        @(posedge clk);

        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] After res_senderr, senderr should be 0, got %b", senderr);
        end

        // All checks passed
        $display("PASS: [REQ_02]");
        $finish;
    end

endmodule
