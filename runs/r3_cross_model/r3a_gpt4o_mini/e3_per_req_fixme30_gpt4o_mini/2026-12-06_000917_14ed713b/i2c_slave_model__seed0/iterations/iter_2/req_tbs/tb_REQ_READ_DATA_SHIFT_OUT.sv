module tb_REQ_READ_DATA_SHIFT_OUT;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 4;
    
    // DUT Signals
    reg scl;
    wire sda; // SDA is driven by the DUT
    reg sda_drive; // Internal signal to drive SDA
    
    // Memory for the DUT
    reg [7:0] mem [0:MEM_SIZE-1];
    reg [7:0] expected_data;
    reg [2:0] mem_addr;
    
    // DUT Instance
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Drive SDA line
    assign sda = sda_drive ? 1'b0 : 1'bz; // Drive low when sending data, high impedance otherwise

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Initialize memory with test data
        mem[0] = 8'hAA; // Address 0
        mem[1] = 8'hBB; // Address 1
        mem[2] = 8'hCC; // Address 2
        mem[3] = 8'hDD; // Address 3
        
        // Start the test
        test_read_data_shift();
        
        // End of test
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        $finish;
    end

    // Task to perform read data shift operation
    task test_read_data_shift;
        integer i;
        
        // Send start condition
        sda_drive = 1; // Pull SDA high
        #5;
        sda_drive = 0; // Start condition
        #5;
        
        // Send address with R/W bit (0 for write, 1 for read)
        send_address(I2C_ADR << 1 | 1'b1); // Read operation
        
        // Acknowledge address
        check_ack();
        
        // Send memory address
        mem_addr = 0; // Start from address 0
        send_memory_address(mem_addr);
        
        // Acknowledge memory address
        check_ack();
        
        // Read data from memory
        for (i = 0; i < MEM_SIZE; i++) begin
            expected_data = mem[mem_addr];
            read_data();
            check_data(expected_data);
            mem_addr = mem_addr + 1; // Increment memory address
        end
        
        // Send stop condition
        send_stop();
    endtask

    // Task to send address
    task send_address(input logic [7:0] address);
        integer j;
        for (j = 0; j < 8; j++) begin
            sda_drive = address[7 - j]; // Send MSB first
            #5; // Wait for clock
            @(posedge scl); // Wait for clock high
            @(negedge scl); // Wait for clock low
        end
    endtask

    // Task to send memory address
    task send_memory_address(input logic [2:0] address);
        integer j;
        for (j = 0; j < 8; j++) begin
            sda_drive = address[7 - j]; // Send MSB first
            #5; // Wait for clock
            @(posedge scl); // Wait for clock high
            @(negedge scl); // Wait for clock low
        end
    endtask

    // Task to read data
    task read_data;
        integer j;
        for (j = 0; j < 8; j++) begin
            @(posedge scl); // Wait for clock high
            sda_drive = mem[mem_addr][7 - j]; // Shift out data
            @(negedge scl); // Wait for clock low
        end
    endtask

    // Task to check acknowledgment
    task check_ack;
        #5; // Allow time for DUT to respond
        sda_drive = 1'bz; // Release SDA for DUT to drive
        @(posedge scl); // Wait for clock high
        #5; // Allow time for acknowledgment
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Acknowledgment failed");
        end
        #5; // Wait for clock low
    endtask

    // Task to check data
    task check_data(input logic [7:0] expected);
        #5; // Allow time for data to settle
        if (sda !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Data mismatch: expected %h, got %h", expected, sda);
        end
        #5; // Wait for clock low
    endtask

    // Task to send stop condition
    task send_stop;
        #5;
        sda_drive = 0; // Pull SDA low
        @(posedge scl); // Wait for clock high
        #5;
        sda_drive = 1; // Stop condition
        #5;
    endtask

endmodule
