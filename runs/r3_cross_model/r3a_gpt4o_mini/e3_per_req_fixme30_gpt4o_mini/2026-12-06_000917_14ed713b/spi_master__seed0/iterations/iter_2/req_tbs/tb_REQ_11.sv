module tb_REQ_11;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
    reg [WORD_LEN-1:0] data;
    reg wr;
    reg rd;
    reg [PRESCALLER_SIZE-1:0] prescaller;
    reg lsbfirst;
    reg [1:0] mode;
    reg res_senderr;
    reg miso;
    
    wire buffempty;
    wire sck;
    wire mosi;
    wire ss; // ss remains a wire as per DUT definition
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
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;
        #10;

        // Test case for CPOL = 0
        test_spi_mode(2'b00); // CPOL = 0, CPHA = 0
        #100; // Wait for some time to observe sck

        // Test case for CPOL = 1
        test_spi_mode(2'b10); // CPOL = 1, CPHA = 0
        #100; // Wait for some time to observe sck

        // End of test
        $display("PASS: [REQ_11]");
        $finish;
    end

    // Task to test SPI mode
    task test_spi_mode(input [1:0] spi_mode);
        // Initialize signals
        mode = spi_mode;
        prescaller = 3'b000; // Prescaler set to 1
        lsbfirst = 0; // MSB first
        res_senderr = 0; // Reset send error flag
        wr = 0; // No write operation
        rd = 0; // No read operation

        // Select slave
        #10; // Wait for stabilization

        // Perform a write operation to initiate the SPI transaction
        data = 8'hAA; // Example data to write
        wr = 1; // Trigger write operation
        #10; // Allow time for the write operation to complete
        wr = 0; // Deassert write

        // Check SCK behavior based on CPOL
        if (spi_mode[1] == 0) begin // CPOL = 0
            if (sck !== 0) begin
                $fatal(1, "FAIL: [REQ_11] SCK should be low when CPOL is 0");
            end
        end else begin // CPOL = 1
            if (sck !== 1) begin
                $fatal(1, "FAIL: [REQ_11] SCK should be high when CPOL is 1");
            end
        end
    endtask

endmodule
