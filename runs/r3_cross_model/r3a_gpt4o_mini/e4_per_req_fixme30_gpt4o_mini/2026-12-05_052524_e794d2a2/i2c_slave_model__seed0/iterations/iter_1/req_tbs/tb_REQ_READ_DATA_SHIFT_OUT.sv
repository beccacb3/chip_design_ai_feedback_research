module tb_REQ_READ_DATA_SHIFT_OUT;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 4;
    
    // DUT signals
    reg scl;
    reg sda;
    wire sda_out;
    
    // Memory for the DUT
    reg [7:0] mem [0:MEM_SIZE-1];
    reg [7:0] expected_data;
    reg [2:0] mem_addr;
    
    // DUT instance
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda_out)
    );

    // Drive SDA line
    assign sda = (sda_out) ? 1'bz : 1'b0;

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // Initialize memory and run tests
    initial begin
        // Initialize memory with test data
        mem[0] = 8'hAA; // Address 0
        mem[1] = 8'hBB; // Address 1
        mem[2] = 8'hCC; // Address 2
        mem[3] = 8'hDD; // Address 3
        
        // Start the test
        test_read_data_shift();
        
        // End simulation
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        $finish;
    end

    // Task to perform read data shift test
    task test_read_data_shift();
        integer i, j;
        
        // Send start condition
        sda = 1;
        #1; // Wait for stable state
        sda = 0; // Start condition
        #1;

        // Send address with read bit (R/W = 1)
        for (i = 0; i < 8; i++) begin
            sda = I2C_ADR[i];
            #10; // Wait for SCL high
            scl = 1;
            #10; // Wait for SCL low
            scl = 0;
        end
        
        // Acknowledge address
        sda = 0; // Acknowledge
        #10; // Wait for SCL high
        scl = 1;
        #10; // Wait for SCL low
        scl = 0;

        // Send memory address
        mem_addr = 0; // Start from address 0
        for (i = 0; i < 8; i++) begin
            sda = mem_addr[i];
            #10; // Wait for SCL high
            scl = 1;
            #10; // Wait for SCL low
            scl = 0;
        end
        
        // Acknowledge memory address
        sda = 0; // Acknowledge
        #10; // Wait for SCL high
        scl = 1;
        #10; // Wait for SCL low
        scl = 0;

        // Read data from memory
        for (i = 0; i < MEM_SIZE; i++) begin
            expected_data = mem[i];
            // Shift out data
            for (j = 0; j < 8; j++) begin
                #10; // Wait for SCL high
                scl = 1; // Clock high
                #1; // Allow time for output to stabilize
                if (sda_out !== expected_data[7-j]) begin
                    $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Data mismatch at address %0d: expected %0h, got %0h", i, expected_data[7-j], sda_out);
                end
                #10; // Wait for SCL low
                scl = 0; // Clock low
            end
            
            // Acknowledge data
            sda = 0; // Acknowledge
            #10; // Wait for SCL high
            scl = 1;
            #10; // Wait for SCL low
            scl = 0;
            
            // Increment memory address
            mem_addr = mem_addr + 1;
        end
        
        // Stop condition
        sda = 0; // Pull SDA low
        #1; // Wait for stable state
        scl = 1; // Pull SCL high
        #1;
        sda = 1; // Stop condition
        #1;
    endtask

endmodule
