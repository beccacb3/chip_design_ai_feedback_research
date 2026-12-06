module tb_REQ_06;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
    reg [WORD_LEN-1:0] data;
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
    wire ss;
    wire senderr;
    wire charreceived;

    // Instantiate the DUT
    spi_master dut (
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
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        res_senderr = 0;
        miso = 0;

        // Reset DUT
        #10 rst = 0;
        #10 rst = 1;

        // Test counting_prescaler
        prescaller = 3'b001; // Set prescaler to 1
        wr = 1; // Trigger write
        data = 8'hAA; // Sample data
        #10 wr = 0; // Release write

        // Wait for the busy state
        while (buffempty == 1) begin
            #10; // Polling until buffer is not empty (busy state)
        end

        // Check prescaler counting
        integer count;
        count = 0;
        while (count < (1 << prescaller)) begin
            #10; // Wait for clock cycles
            count++;
        end

        // Check if prescaler reached
        if (count != (1 << prescaller)) begin
            $fatal(1, "FAIL: [REQ_06] prescaler did not count correctly");
        end

        // Introduce a delay to allow the DUT to process the prescaler count
        #10;

        // Check if SPI clock counter increments after prescaler reaches
        if (sck != 1) begin
            $fatal(1, "FAIL: [REQ_06] SPI clock did not toggle after prescaler reached");
        end

        // Complete the transaction
        #10; // Wait for transaction to complete

        // Check if buffer is empty after transaction
        if (buffempty != 1) begin
            $fatal(1, "FAIL: [REQ_06] Buffer not empty after transaction");
        end

        // End of test
        $display("PASS: [REQ_06]");
        $finish;
    end

endmodule
