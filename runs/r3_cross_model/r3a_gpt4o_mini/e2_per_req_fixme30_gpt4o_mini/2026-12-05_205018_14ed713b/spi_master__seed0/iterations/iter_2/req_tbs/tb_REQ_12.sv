module tb_REQ_12;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
    reg [WORD_LEN - 1:0] data;
    reg wr;
    reg rd;
    reg [PRESCALLER_SIZE - 1:0] prescaller;
    reg lsbfirst;
    reg [1:0] mode;
    reg res_senderr;
    reg miso;
    wire buffempty;
    wire sck;
    wire mosi;
    reg ss; // Changed to reg for procedural assignment
    wire senderr;
    wire charreceived;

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
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        res_senderr = 0;
        miso = 0;
        wr = 0;
        rd = 0;
        data = 0;
        ss = 1; // Start with ss high

        // Release reset
        #10 rst = 0;

        // Test case 1: ss high, check mosi
        ss = 1; // Deassert slave select
        #10;
        if (mosi !== 1'bz) begin
            $fatal(1, "FAIL: [REQ_12] mosi should be high impedance when ss is high");
        end

        // Test case 2: ss low, check mosi
        ss = 0; // Assert slave select
        data = 8'hA5; // Example data to send
        wr = 1; // Trigger write
        #10;
        wr = 0; // Release write
        #10; // Wait for some time to allow data to be processed

        // Check if mosi reflects internal data
        if (mosi !== data[WORD_LEN - 1]) begin
            $fatal(1, "FAIL: [REQ_12] mosi should reflect internal data when ss is low");
        end

        // Test case 3: ss high again, check mosi
        ss = 1; // Deassert slave select
        #10;
        if (mosi !== 1'bz) begin
            $fatal(1, "FAIL: [REQ_12] mosi should be high impedance when ss is high");
        end

        // End of tests
        $display("PASS: [REQ_12]");
        $finish;
    end

endmodule
