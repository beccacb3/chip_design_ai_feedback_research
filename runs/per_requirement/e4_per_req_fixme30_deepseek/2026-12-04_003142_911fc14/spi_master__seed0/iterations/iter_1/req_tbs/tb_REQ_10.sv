module tb_REQ_10;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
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
    
    // Testbench control
    logic [7:0] data_drive;
    logic data_enable;
    
    // Bidirectional data handling
    assign data = data_enable ? data_drive : 8'hZ;
    
    // DUT instantiation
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
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        data_enable = 0;
        data_drive = 8'h00;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] value);
        @(negedge clk);
        data_enable = 1;
        data_drive = value;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_enable = 0;
    endtask
    
    // Task to wait for transmission completion
    task wait_for_transmission();
        // Wait for busy state to complete
        wait (ss == 1'b0);
        wait (ss == 1'b1);
        @(negedge clk);
    endtask
    
    // Task to wait for charreceived and settle
    task wait_for_charreceived();
        wait (charreceived == 1'b1);
        @(negedge clk);
        @(negedge clk);
    endtask
    
    // Task to check data output with proper timing
    task check_data_output(input [7:0] expected, input string scenario);
        // Assert rd at negedge
        @(negedge clk);
        rd = 1;
        // Wait for posedge to allow DUT to update output
        @(posedge clk);
        // Sample at negedge after output settles
        @(negedge clk);
        if (data !== expected) begin
            $fatal(1, "FAIL: [REQ_10] %s: data output = %h, expected %h", scenario, data, expected);
        end
        // Deassert rd
        rd = 0;
        @(negedge clk);
    endtask
    
    // Task to check high-impedance when read inactive
    task check_high_impedance(input string scenario);
        // Ensure rd is deasserted
        @(negedge clk);
        rd = 0;
        // Wait for posedge to allow DUT to release bus
        @(posedge clk);
        // Sample at negedge after output settles
        @(negedge clk);
        if (data !== 8'hZ) begin
            $fatal(1, "FAIL: [REQ_10] %s: data output = %h, expected high-impedance", scenario, data);
        end
    endtask
    
    // Test read_active scenario
    task test_read_active();
        logic [7:0] expected_data;
        
        // Reset DUT
        reset_dut();
        
        // Write data to DUT
        write_data(8'hA5);
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        // Wait for charreceived to be asserted and settle
        wait_for_charreceived();
        
        // Check data output when read is asserted
        expected_data = 8'hA5;
        check_data_output(expected_data, "Read active");
    endtask
    
    // Test read_inactive scenario
    task test_read_inactive();
        logic [7:0] expected_data;
        
        // Reset DUT
        reset_dut();
        
        // Write data to DUT
        write_data(8'h5A);
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        // Wait for charreceived to be asserted and settle
        wait_for_charreceived();
        
        // Check data is high-impedance when read is not asserted
        check_high_impedance("Read inactive");
        
        // Verify data becomes available when read is asserted
        expected_data = 8'h5A;
        check_data_output(expected_data, "Read inactive then active");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 0;
        wr = 0;
        rd = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        data_enable = 0;
        data_drive = 8'h00;
        
        // Run tests
        test_read_active();
        test_read_inactive();
        
        // All tests passed
        $display("PASS: [REQ_10]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_10] Testbench timeout");
    end
    
endmodule
