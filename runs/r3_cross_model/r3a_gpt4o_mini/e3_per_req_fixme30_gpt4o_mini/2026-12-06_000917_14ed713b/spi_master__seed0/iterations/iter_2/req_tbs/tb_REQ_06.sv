module tb_REQ_06;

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
    wire ss;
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
        wr = 0;
        rd = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        res_senderr = 0;
        miso = 0;

        // Release reset
        #10 rst = 0;

        // Test counting prescaler
        test_counting_prescaler();

        // Test prescaler reached
        test_prescaler_reached();

        // End simulation
        $display("PASS: [REQ_06]");
        $finish;
    end

    // Task to test counting prescaler
    task test_counting_prescaler;
        integer i;
        begin
            // Set prescaler to a non-zero value
            prescaller = 3'b010; // Prescaler value of 2
            wr = 1; // Trigger write
            data = 8'hAA; // Sample data
            #10 wr = 0; // Release write

            // Wait for the DUT to process
            #100;

            // Check if the prescaler counter increments
            for (i = 0; i < 4; i++) begin
                @(posedge clk);
                // Check if the SPI clock is toggling as expected
                if (sck !== (i % 2)) begin
                    $fatal(1, "FAIL: [REQ_06] Prescaler counter did not increment correctly.");
                end
            end
        end
    endtask

    // Task to test prescaler reached
    task test_prescaler_reached;
        begin
            // Set prescaler to a value that will be reached
            prescaller = 3'b001; // Prescaler value of 1
            wr = 1; // Trigger write
            data = 8'h55; // Sample data
            #10 wr = 0; // Release write

            // Wait for the DUT to process
            #100;

            // Check if the SPI clock counter increments after prescaler reached
            @(posedge clk);
            if (sck !== 1) begin
                $fatal(1, "FAIL: [REQ_06] SPI clock did not increment after prescaler reached.");
            end
        end
    endtask

endmodule
