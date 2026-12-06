module tb_REQ_07;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
    wire [WORD_LEN-1:0] data; // Change to wire for inout compatibility
    reg wr;
    reg rd;
    reg [2:0] prescaller;
    reg lsbfirst;
    reg [1:0] mode;
    reg res_senderr;
    reg miso;
    wire buffempty;
    wire sck;
    wire mosi;
    wire senderr;
    wire charreceived;
    wire ss; // Change to wire for output compatibility

    // Instantiate the DUT
    spi_master #(.WORD_LEN(WORD_LEN), .PRESCALLER_SIZE(PRESCALLER_SIZE)) dut (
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
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 0; // MSB first
        mode = 2'b00; // SPI mode 0
        res_senderr = 0;
        miso = 0; // Initialize MISO
        #10 rst = 0; // Reset DUT
        #10 rst = 1;

        // Test cases
        test_msb_shift_miso_0();
        test_msb_shift_miso_1();
        test_lsb_shift_miso_0();
        test_lsb_shift_miso_1();

        // End of tests
        $display("PASS: [REQ_07]");
        $finish;
    end

    // Test case for MSB first with MISO = 0
    task test_msb_shift_miso_0();
        reg [WORD_LEN-1:0] temp_data = 8'b10101010; // Data to send
        assign data = temp_data; // Drive data
        wr = 1; // Trigger write
        #10 wr = 0; // Release write
        prescaller = 3'b001; // Set prescaler for clock
        lsbfirst = 0; // MSB first
        mode = 2'b00; // SPI mode 0
        miso = 0; // Set MISO to 0
        #20; // Wait for some clock cycles

        // Check the output
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_07] Expected mosi to be 1, got %b", mosi);
        if (charreceived !== 1'b1) $fatal(1, "FAIL: [REQ_07] Expected charreceived to be 1, got %b", charreceived);
    endtask

    // Test case for MSB first with MISO = 1
    task test_msb_shift_miso_1();
        reg [WORD_LEN-1:0] temp_data = 8'b10101010; // Data to send
        assign data = temp_data; // Drive data
        wr = 1; // Trigger write
        #10 wr = 0; // Release write
        prescaller = 3'b001; // Set prescaler for clock
        lsbfirst = 0; // MSB first
        mode = 2'b00; // SPI mode 0
        miso = 1; // Set MISO to 1
        #20; // Wait for some clock cycles

        // Check the output
        if (mosi !== 1'b1) $fatal(1, "FAIL: [REQ_07] Expected mosi to be 1, got %b", mosi);
        if (charreceived !== 1'b1) $fatal(1, "FAIL: [REQ_07] Expected charreceived to be 1, got %b", charreceived);
    endtask

    // Test case for LSB first with MISO = 0
    task test_lsb_shift_miso_0();
        reg [WORD_LEN-1:0] temp_data = 8'b10101010; // Data to send
        assign data = temp_data; // Drive data
        wr = 1; // Trigger write
        #10 wr = 0; // Release write
        prescaller = 3'b001; // Set prescaler for clock
        lsbfirst = 1; // LSB first
        mode = 2'b00; // SPI mode 0
        miso = 0; // Set MISO to 0
        #20; // Wait for some clock cycles

        // Check the output
        if (mosi !== 1'b0) $fatal(1, "FAIL: [REQ_07] Expected mosi to be 0, got %b", mosi);
        if (charreceived !== 1'b1) $fatal(1, "FAIL: [REQ_07] Expected charreceived to be 1, got %b", charreceived);
    endtask

    // Test case for LSB first with MISO = 1
    task test_lsb_shift_miso_1();
        reg [WORD_LEN-1:0] temp_data = 8'b10101010; // Data to send
        assign data = temp_data; // Drive data
        wr = 1; // Trigger write
        #10 wr = 0; // Release write
        prescaller = 3'b001; // Set prescaler for clock
        lsbfirst = 1; // LSB first
        mode = 2'b00; // SPI mode 0
        miso = 1; // Set MISO to 1
        #20; // Wait for some clock cycles

        // Check the output
        if (mosi !== 1'b0) $fatal(1, "FAIL: [REQ_07] Expected mosi to be 0, got %b", mosi);
        if (charreceived !== 1'b1) $fatal(1, "FAIL: [REQ_07] Expected charreceived to be 1, got %b", charreceived);
    endtask

endmodule
